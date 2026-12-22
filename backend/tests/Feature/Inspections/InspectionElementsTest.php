<?php

declare(strict_types=1);

use App\Modules\Inspections\Actions\AddInspectionElement;
use App\Modules\Inspections\Models\InspectionElement;
use Illuminate\Database\QueryException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Inspections\InspectionsRecordingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantWriteContext as W;

beforeEach(function (): void {
    I::monde($this);
    $this->id = (string) I::brouillon($this)->assertCreated()->json('data.id');
});

it('valide l\'élément en liste blanche : condition, texte, relevé, clé, photos', function (): void {
    I::element($this, $this->id, ['condition' => 'cassé'])->assertUnprocessable()->assertJsonValidationErrors('condition');
    I::element($this, $this->id, ['zone' => str_repeat('a', 81)])->assertUnprocessable()->assertJsonValidationErrors('zone');
    I::element($this, $this->id, ['type' => ''])->assertUnprocessable()->assertJsonValidationErrors('type');
    I::element($this, $this->id, ['comment' => str_repeat('a', 1001)])->assertUnprocessable()->assertJsonValidationErrors('comment');
    I::element($this, $this->id, ['meter_reading' => '-3'])->assertUnprocessable()->assertJsonValidationErrors('meter_reading');
    I::element($this, $this->id, ['meter_reading' => 'abc'])->assertUnprocessable()->assertJsonValidationErrors('meter_reading');
    I::element($this, $this->id, ['meter_reading' => '1.2345'])->assertUnprocessable()->assertJsonValidationErrors('meter_reading');
    I::element($this, $this->id, ['client_id' => 'pas-un-uuid'])->assertUnprocessable()->assertJsonValidationErrors('client_id');
    I::element($this, $this->id, ['photos' => array_map(fn (int $i): UploadedFile => I::photo("p{$i}.jpg"), range(1, 6))])->assertUnprocessable()->assertJsonValidationErrors('photos');
    I::element($this, $this->id, ['photos' => [W::pdf('plan.pdf')]])->assertUnprocessable();
    I::element($this, $this->id, ['photos' => [UploadedFile::fake()->create('lourde.jpg', 6200, 'image/jpeg')]])->assertUnprocessable();

    expect(DB::table('inspection_elements')->count())->toBe(0);
});

it('accepte cinq photos et normalise le relevé, virgule ou point', function (): void {
    $cinq = I::element($this, $this->id, ['photos' => array_map(fn (int $i): UploadedFile => I::photo("p{$i}.jpg"), range(1, 5)), 'meter_reading' => '0,5'])->assertCreated();
    $entier = I::element($this, $this->id, ['meter_reading' => '1234'])->assertCreated();
    $sans = I::element($this, $this->id, ['comment' => null])->assertCreated();

    expect($cinq->json('data.photos'))->toHaveCount(5)->and($cinq->json('data.meter_reading'))->toBe('0.500')
        ->and($entier->json('data.meter_reading'))->toBe('1234.000')
        ->and($sans->json('data.meter_reading'))->toBeNull()->and($sans->json('data.comment'))->toBeNull()
        ->and(I::envoyer($this, 'get', "/inspections/{$this->id}")->json('data.elements_count'))->toBe(3);
});

it('rejoue un élément par client_id et refuse un autre contenu sous la même clé', function (): void {
    $cle = (string) Str::uuid7();
    $premier = I::element($this, $this->id, ['client_id' => $cle, 'meter_reading' => '10,5', 'photos' => [I::photo()]])->assertCreated()->json('data.id');

    I::element($this, $this->id, ['client_id' => $cle, 'meter_reading' => '10.5', 'photos' => [I::photo()]])->assertOk()->assertJsonPath('data.id', $premier);
    I::element($this, $this->id, ['client_id' => $cle, 'meter_reading' => '10.5', 'condition' => 'broken', 'photos' => [I::photo()]])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    I::element($this, $this->id, ['client_id' => $cle, 'meter_reading' => '10.5'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');

    expect(DB::table('inspection_elements')->count())->toBe(1)->and(DB::table('inspection_element_photos')->count())->toBe(1);
});

it('refuse un élément sur un état clôturé, mais rejoue un envoi déjà reçu', function (): void {
    $cle = (string) Str::uuid7();
    I::element($this, $this->id, ['client_id' => $cle])->assertCreated();
    I::cloturer($this, $this->id)->assertOk();

    I::element($this, $this->id)->assertConflict()->assertJsonPath('code', 'inspection_not_in_progress');
    I::element($this, $this->id, ['client_id' => $cle])->assertOk();

    expect(DB::table('inspection_elements')->count())->toBe(1);
});

it('limite un état à 300 éléments', function (): void {
    L::dans($this->org, function (): void {
        foreach (range(1, 300) as $rang) {
            InspectionElement::query()->create(['inspection_id' => $this->id, 'zone' => 'Salon', 'type' => 'Murs', 'condition' => 'ok', 'position' => $rang, 'client_id' => (string) Str::uuid7()]);
        }
    });

    I::element($this, $this->id)->assertConflict()->assertJsonPath('code', 'inspection_elements_limit');
    expect(DB::table('inspection_elements')->count())->toBe(300)->and(AddInspectionElement::MAX_ELEMENTS)->toBe(300);
});

it('numérote les éléments dans l\'ordre de saisie et les fige en base', function (): void {
    I::element($this, $this->id, ['zone' => 'Cave'])->assertCreated()->assertJsonPath('data.position', 1);
    I::element($this, $this->id, ['zone' => 'Garage', 'photos' => [I::photo()]])->assertCreated()->assertJsonPath('data.position', 2);

    expect(fn () => DB::table('inspection_elements')->update(['zone' => 'Autre']))->toThrow(QueryException::class)
        ->and(fn () => DB::table('inspection_elements')->delete())->toThrow(QueryException::class)
        ->and(fn () => DB::table('inspection_element_photos')->update(['position' => 9]))->toThrow(QueryException::class)
        ->and(fn () => DB::table('inspection_element_photos')->delete())->toThrow(QueryException::class);
});

it('cloisonne les éléments et leurs photos : 401, 403, 404 hors organisation, jamais lisibles du locataire', function (): void {
    $element = I::element($this, $this->id, ['photos' => [I::photo()]])->assertCreated();
    $photo = $element->json('data.photos.0.id');
    $autre = T::organisation('Immo Loire');
    $etranger = L::titulaire($autre);

    I::element($this, $this->id, [], $this->w['accountant'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    I::envoyer($this, 'get', "/inspection-element-photos/{$photo}", [], $this->w['accountant'])->assertForbidden();
    I::envoyer($this, 'get', "/inspection-element-photos/{$photo}", [], $etranger, $autre)->assertNotFound()->assertJsonPath('code', 'inspection_not_found');
    I::envoyer($this, 'get', '/inspection-element-photos/'.Str::uuid7())->assertNotFound();
    I::envoyer($this, 'get', "/inspections/{$this->id}", [], $etranger, $autre)->assertNotFound();

    auth()->forgetGuards();
    $this->postJson(I::url($this, "/inspections/{$this->id}/elements"))->assertUnauthorized();
    $this->getJson(I::url($this, "/inspection-element-photos/{$photo}"))->assertUnauthorized();

    $fichier = DB::table('inspection_element_photos')->value('stored_file_id');
    I::envoyer($this, 'get', "/documents/{$fichier}")->assertNotFound();
    T::comme($this, $this->w['moi']['user'])->getJson("/api/v1/tenant/inspection-files/{$photo}")->assertNotFound();
});

it('retire l\'EXIF des photos de saisie', function (): void {
    $jpeg = imagecreatetruecolor(20, 20);
    ob_start();
    imagejpeg($jpeg);
    $contenu = (string) ob_get_clean();
    $exif = pack('n', 0xFFE1).pack('n', 28).'Exif'."\0\0".'MM'.pack('n', 42).pack('N', 8).pack('n', 0).pack('N', 0).'GPSPOSITIONSECRETE';
    $avecExif = substr($contenu, 0, 2).$exif.substr($contenu, 2);

    $id = I::element($this, $this->id, ['photos' => [UploadedFile::fake()->createWithContent('gps.jpg', $avecExif)]])->assertCreated()->json('data.photos.0.id');
    $corps = I::envoyer($this, 'get', "/inspection-element-photos/{$id}")->assertOk()->streamedContent();

    expect($avecExif)->toContain('GPSPOSITIONSECRETE')->and($corps)->not->toContain('GPSPOSITIONSECRETE')->not->toContain('Exif');
});
