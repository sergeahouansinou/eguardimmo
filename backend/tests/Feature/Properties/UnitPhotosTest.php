<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Database\QueryException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    Storage::fake('documents');
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org);
    $this->lot = C::lot($this->org, $this->site);
    $this->url = C::url($this->org, "/units/{$this->lot->id}/photos");
    $this->actingAs($this->titulaire);
});

function imageDeLot(string $nom = 'salon.jpg', int $nuance = 40, ?string $exif = null): UploadedFile
{
    $image = imagecreatetruecolor(32, 32);
    imagefill($image, 0, 0, imagecolorallocate($image, 200, $nuance, 40));
    $chemin = (string) tempnam(sys_get_temp_dir(), 'ph');
    imagejpeg($image, $chemin);
    $octets = (string) file_get_contents($chemin);
    @unlink($chemin);

    if ($exif !== null) {
        $segment = "Exif\0\0".$exif;
        $octets = substr($octets, 0, 2)."\xFF\xE1".pack('n', strlen($segment) + 2).$segment.substr($octets, 2);
    }

    return UploadedFile::fake()->createWithContent($nom, $octets);
}

function deposerPhotoDeLot(string $url, UploadedFile $fichier, array $corps = []): TestResponse
{
    return test()->post($url, ['photo' => $fichier, ...$corps], ['Accept' => 'application/json']);
}

function deposerN(int $nombre): array
{
    $ids = [];

    for ($i = 1; $i <= $nombre; $i++) {
        $ids[] = deposerPhotoDeLot(test()->url, imageDeLot("p{$i}.jpg", $i * 10))->assertCreated()->json('data.id');
    }

    return $ids;
}

it('exige un jeton, la bonne organisation et, pour écrire, owner, admin ou manager', function (): void {
    $photo = deposerPhotoDeLot($this->url, imageDeLot())->assertCreated()->json('data.id');
    $lectures = [$this->url, "{$this->url}/{$photo}/file"];
    $ecritures = [
        ['post', $this->url, ['photo' => imageDeLot('b.jpg', 90)]],
        ['patch', "{$this->url}/{$photo}", ['caption' => 'Séjour']],
        ['post', "{$this->url}/reorder", ['photo_ids' => [$photo]]],
        ['delete', "{$this->url}/{$photo}", []],
    ];

    auth()->forgetGuards();
    foreach ($lectures as $url) {
        $this->getJson($url)->assertUnauthorized();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($lectures as $url) {
        $this->get($url, ['Accept' => 'application/json'])->assertOk();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ($lectures as $url) {
        $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    deposerPhotoDeLot($this->url, imageDeLot('c.jpg', 120))->assertCreated();
    $this->deleteJson("{$this->url}/{$photo}")->assertNoContent();
});

it('cloisonne par organisation et par lot : 404 pour le lot ou la photo d\'un autre', function (): void {
    $photo = deposerPhotoDeLot($this->url, imageDeLot())->assertCreated()->json('data.id');
    $autreLot = C::lot($this->org, $this->site, 'apartment', ['reference' => 'B-2']);
    $urlAutreLot = C::url($this->org, "/units/{$autreLot->id}/photos");

    foreach ([['patch', "{$urlAutreLot}/{$photo}", ['caption' => 'x']], ['delete', "{$urlAutreLot}/{$photo}", []]] as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
    }
    $this->getJson("{$urlAutreLot}/{$photo}/file")->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
    $this->postJson("{$urlAutreLot}/reorder", ['photo_ids' => [$photo]])->assertUnprocessable()->assertJsonPath('code', 'unit_photos_order_invalid');
    $this->getJson($urlAutreLot)->assertOk()->assertJsonCount(0, 'data');

    $voisine = C::organisation();
    $siteVoisin = C::site($voisine);
    $lotVoisin = C::lot($voisine, $siteVoisin);
    C::changerDeCompte($this, C::titulaire($voisine));
    $urlVoisine = C::url($voisine, "/units/{$this->lot->id}/photos");

    $this->getJson($urlVoisine)->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    $this->getJson("{$urlVoisine}/{$photo}/file")->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    $this->patchJson("{$urlVoisine}/{$photo}", ['caption' => 'x'])->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    $this->deleteJson("{$urlVoisine}/{$photo}")->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    deposerPhotoDeLot($urlVoisine, imageDeLot())->assertNotFound()->assertJsonPath('code', 'unit_not_found');

    $urlLotVoisin = C::url($voisine, "/units/{$lotVoisin->id}/photos");
    $this->patchJson("{$urlLotVoisin}/{$photo}", ['caption' => 'x'])->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
    $this->getJson("{$urlLotVoisin}/{$photo}/file")->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
    $this->deleteJson("{$urlLotVoisin}/{$photo}")->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
});

it('dépose une photo : fichier stocké en privé, forme exacte, relue par la liste', function (): void {
    $cree = deposerPhotoDeLot($this->url, imageDeLot('salon.jpg'), ['caption' => '  Séjour lumineux  '])->assertCreated();
    $id = $cree->json('data.id');

    expect($cree->json('data'))->toBe([
        'id' => $id,
        'caption' => 'Séjour lumineux',
        'is_cover' => true,
        'position' => 1,
        'content_type' => 'image/jpeg',
        'size_bytes' => $cree->json('data.size_bytes'),
    ])->and($cree->json('data.size_bytes'))->toBeInt()->toBeGreaterThan(0);

    $ligne = DB::table('unit_photos')->where('id', $id)->first();
    $fichier = DB::table('stored_files')->where('id', $ligne->stored_file_id)->first();

    expect($ligne->organization_id)->toBe($this->org->id)->and($ligne->unit_id)->toBe($this->lot->id)
        ->and($fichier->disk)->toBe('documents')->and($fichier->mime_type)->toBe('image/jpeg')
        ->and($fichier->path)->not->toContain('salon')
        ->and(Storage::disk('documents')->exists($fichier->path))->toBeTrue();

    $liste = $this->getJson($this->url)->assertOk();
    expect($liste->json('data'))->toBe([$cree->json('data')]);
});

it('retire EXIF et position GPS de l\'image stockée', function (): void {
    $id = deposerPhotoDeLot($this->url, imageDeLot('gps.jpg', 40, 'GPSLatitude=48.8566;Make=SecretCam'))->assertCreated()->json('data.id');
    $chemin = DB::table('stored_files')->where('id', DB::table('unit_photos')->where('id', $id)->value('stored_file_id'))->value('path');
    $contenu = Storage::disk('documents')->get($chemin);

    expect($contenu)->not->toContain('SecretCam')->and($contenu)->not->toContain('GPSLatitude')
        ->and(@imagecreatefromstring($contenu))->not->toBeFalse();
});

it('lit le type sur le contenu : un faux JPEG et un PDF sont refusés, sans rien stocker', function (): void {
    $faux = UploadedFile::fake()->createWithContent('maison.jpg', 'ceci est du texte, pas une image');
    deposerPhotoDeLot($this->url, $faux)->assertUnprocessable()->assertJsonPath('code', 'unit_photo_invalid');

    $pdf = UploadedFile::fake()->createWithContent('plan.png', "%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF");
    deposerPhotoDeLot($this->url, $pdf)->assertUnprocessable()->assertJsonPath('code', 'unit_photo_invalid');

    expect(DB::table('unit_photos')->count())->toBe(0)->and(DB::table('stored_files')->count())->toBe(0);
});

it('refuse une photo de plus de 8 Mo, une légende trop longue et l\'absence de fichier', function (): void {
    deposerPhotoDeLot($this->url, UploadedFile::fake()->create('lourde.jpg', 8193, 'image/jpeg'))->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    deposerPhotoDeLot($this->url, imageDeLot(), ['caption' => str_repeat('a', 161)])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    $this->postJson($this->url, [])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');

    expect(DB::table('unit_photos')->count())->toBe(0);
});

it('refuse la 13e photo d\'un lot, sans stocker de fichier de plus', function (): void {
    deposerN(12);
    $fichiers = DB::table('stored_files')->count();

    deposerPhotoDeLot($this->url, imageDeLot('trop.jpg', 250))->assertUnprocessable()->assertJsonPath('code', 'unit_photos_limit');

    expect(DB::table('unit_photos')->count())->toBe(12)->and(DB::table('stored_files')->count())->toBe($fichiers);
    $autreLot = C::lot($this->org, $this->site, 'apartment', ['reference' => 'B-2']);
    deposerPhotoDeLot(C::url($this->org, "/units/{$autreLot->id}/photos"), imageDeLot('autre.jpg', 251))->assertCreated();
});

it('désigne la première photo comme couverture, puis change de couverture sans jamais en avoir deux', function (): void {
    [$premiere, $seconde] = deposerN(2);

    expect($this->getJson($this->url)->json('data.*.is_cover'))->toBe([true, false]);

    $this->patchJson("{$this->url}/{$seconde}", ['is_cover' => true])->assertOk()->assertJsonPath('data.is_cover', true)->assertJsonPath('data.id', $seconde);

    expect($this->getJson($this->url)->json('data.*.is_cover'))->toBe([false, true])
        ->and(DB::table('unit_photos')->where('unit_id', $this->lot->id)->where('is_cover', true)->count())->toBe(1);

    $this->patchJson("{$this->url}/{$seconde}", ['is_cover' => true])->assertOk();
    $this->patchJson("{$this->url}/{$premiere}", ['is_cover' => false])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    expect($this->getJson($this->url)->json('data.*.is_cover'))->toBe([false, true]);
});

it('la base refuse une seconde couverture sur le même lot', function (): void {
    [$premiere, $seconde] = deposerN(2);

    expect(fn () => DB::table('unit_photos')->where('id', $seconde)->update(['is_cover' => true]))->toThrow(QueryException::class);
    expect(DB::table('unit_photos')->where('id', $premiere)->value('is_cover'))->toBe(1);
});

it('modifie et efface la légende', function (): void {
    $id = deposerPhotoDeLot($this->url, imageDeLot(), ['caption' => 'Salon'])->assertCreated()->json('data.id');

    $this->patchJson("{$this->url}/{$id}", ['caption' => 'Séjour'])->assertOk()->assertJsonPath('data.caption', 'Séjour')->assertJsonPath('data.is_cover', true);
    $this->patchJson("{$this->url}/{$id}", ['caption' => null])->assertOk()->assertJsonPath('data.caption', null);
    $this->patchJson("{$this->url}/{$id}", ['caption' => str_repeat('a', 161)])->assertUnprocessable();
    $this->patchJson("{$this->url}/{$id}", [])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
});

it('supprime la couverture : la première restante la remplace, les positions se resserrent, le fichier est purgé', function (): void {
    [$premiere, $seconde, $troisieme] = deposerN(3);
    $chemin = DB::table('stored_files')->where('id', DB::table('unit_photos')->where('id', $premiere)->value('stored_file_id'))->value('path');
    expect(Storage::disk('documents')->exists($chemin))->toBeTrue();

    $this->deleteJson("{$this->url}/{$premiere}")->assertNoContent();

    $liste = $this->getJson($this->url)->assertOk();
    expect($liste->json('data.*.id'))->toBe([$seconde, $troisieme])
        ->and($liste->json('data.*.is_cover'))->toBe([true, false])
        ->and($liste->json('data.*.position'))->toBe([1, 2])
        ->and(DB::table('stored_files')->where('path', $chemin)->count())->toBe(0)
        ->and(Storage::disk('documents')->exists($chemin))->toBeFalse();

    $this->deleteJson("{$this->url}/{$troisieme}")->assertNoContent();
    expect($this->getJson($this->url)->json('data.*.is_cover'))->toBe([true]);

    $this->deleteJson("{$this->url}/{$seconde}")->assertNoContent();
    $this->getJson($this->url)->assertOk()->assertJsonCount(0, 'data');
    $this->deleteJson("{$this->url}/{$seconde}")->assertNotFound()->assertJsonPath('code', 'unit_photo_not_found');
});

it('réordonne les photos et refuse une liste incomplète, étrangère ou doublée', function (): void {
    [$a, $b, $c] = deposerN(3);

    $this->postJson("{$this->url}/reorder", ['photo_ids' => [$c, $a, $b]])->assertNoContent();
    $liste = $this->getJson($this->url)->assertOk();
    expect($liste->json('data.*.id'))->toBe([$c, $a, $b])->and($liste->json('data.*.position'))->toBe([1, 2, 3])
        ->and($liste->json('data.*.is_cover'))->toBe([false, true, false]);

    foreach ([[$c, $a], [$c, $a, $b, $b], [$c, $a, 'c9a1d7a0-0000-7000-8000-000000000000'], []] as $liste) {
        $this->postJson("{$this->url}/reorder", ['photo_ids' => $liste])->assertUnprocessable();
    }
    $this->postJson("{$this->url}/reorder", ['photo_ids' => [$c, $a]])->assertUnprocessable()->assertJsonPath('code', 'unit_photos_order_invalid');
    $this->postJson("{$this->url}/reorder", ['photo_ids' => [$c, $a, 'c9a1d7a0-0000-7000-8000-000000000000']])->assertUnprocessable()->assertJsonPath('code', 'unit_photos_order_invalid');

    expect($this->getJson($this->url)->json('data.*.id'))->toBe([$c, $a, $b]);
});

it('sert l\'image en privé, en ligne, sans détection de type', function (): void {
    $id = deposerPhotoDeLot($this->url, imageDeLot())->assertCreated()->json('data.id');
    $chemin = DB::table('stored_files')->where('id', DB::table('unit_photos')->where('id', $id)->value('stored_file_id'))->value('path');

    $reponse = $this->get("{$this->url}/{$id}/file")->assertOk();

    expect($reponse->headers->get('Content-Type'))->toBe('image/jpeg')
        ->and($reponse->headers->get('Cache-Control'))->toContain('private')
        ->and($reponse->headers->get('X-Content-Type-Options'))->toBe('nosniff')
        ->and($reponse->headers->get('Content-Disposition'))->toBe('inline')
        ->and($reponse->streamedContent())->toBe(Storage::disk('documents')->get($chemin));
});

it('annonce le nombre de photos et la couverture dans la liste, la fiche et les annexes des lots', function (): void {
    $vide = C::lot($this->org, $this->site, 'apartment', ['reference' => 'B-2']);
    [$premiere, $seconde] = deposerN(2);
    $this->patchJson("{$this->url}/{$seconde}", ['is_cover' => true])->assertOk();

    $liste = collect($this->getJson(C::url($this->org, '/units'))->assertOk()->json('data'))->keyBy('id');

    expect($liste[$this->lot->id]['photo_count'])->toBe(2)->and($liste[$this->lot->id]['cover_photo_id'])->toBe($seconde)
        ->and($liste[$vide->id]['photo_count'])->toBe(0)->and($liste[$vide->id]['cover_photo_id'])->toBeNull();

    $this->getJson(C::url($this->org, "/units/{$this->lot->id}"))->assertOk()->assertJsonPath('data.photo_count', 2)->assertJsonPath('data.cover_photo_id', $seconde);
    $this->getJson(C::url($this->org, "/units/{$vide->id}"))->assertOk()->assertJsonPath('data.photo_count', 0)->assertJsonPath('data.cover_photo_id', null);
    $this->getJson(C::url($this->org, "/units/{$this->lot->id}/annexes"))->assertOk()->assertJsonPath('data.photo_count', 2)->assertJsonPath('data.cover_photo_id', $seconde);

    $this->deleteJson("{$this->url}/{$seconde}")->assertNoContent();
    expect(collect($this->getJson(C::url($this->org, '/units'))->json('data'))->firstWhere('id', $this->lot->id))->toMatchArray(['photo_count' => 1, 'cover_photo_id' => $premiere]);
});

it('ne multiplie pas les requêtes de la liste des lots avec le nombre de lots photographiés', function (): void {
    $compter = function (): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(C::url($this->org, '/units'))->assertOk();
        $requetes = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $requetes;
    };

    $avant = $compter();

    foreach (['B-1', 'B-2', 'B-3', 'B-4'] as $reference) {
        $lot = C::lot($this->org, $this->site, 'apartment', ['reference' => $reference]);
        deposerPhotoDeLot(C::url($this->org, "/units/{$lot->id}/photos"), imageDeLot("{$reference}.jpg", random_int(1, 250)))->assertCreated();
    }

    expect($compter())->toBe($avant);
});

it('journalise le dépôt et la suppression', function (): void {
    $id = deposerPhotoDeLot($this->url, imageDeLot())->assertCreated()->json('data.id');
    $this->deleteJson("{$this->url}/{$id}")->assertNoContent();

    $actions = DB::table('audit_logs')->where('subject_type', 'unit_photo')->where('subject_id', $id)->pluck('action')->all();

    expect($actions)->toContain('unit_photo.created')->toContain('unit_photo.deleted');
});
