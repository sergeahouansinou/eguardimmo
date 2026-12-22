<?php

declare(strict_types=1);

use App\Modules\Inspections\Events\InspectionPublished;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Str;
use Tests\Feature\Inspections\InspectionsRecordingContext as I;
use Tests\Feature\Leases\LeasesContext;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantWriteContext as W;

beforeEach(function (): void {
    I::monde($this);
});

it('mène un état des lieux du brouillon à la publication : éléments avec photos, clôture avec un refus, lecture du locataire', function (): void {
    Event::fake([InspectionPublished::class]);

    $brouillon = I::brouillon($this, ['notes' => 'Clés remises en main propre.'])->assertCreated();
    $id = $brouillon->json('data.id');

    expect($brouillon->json('data'))->toMatchArray([
        'reference' => 'INS-000001', 'status' => 'in_progress', 'notes' => 'Clés remises en main propre.', 'signatories' => [],
        'stored_file_id' => null, 'client' => null, 'has_identity_document' => false, 'closed_at' => null, 'elements_count' => 0, 'lock_version' => 1,
    ])->and($brouillon->json('data'))->not->toHaveKey('elements');

    $element = I::element($this, $id, [
        'zone' => 'Cuisine', 'type' => 'Compteur d\'eau', 'condition' => 'damaged', 'comment' => 'Joint abîmé', 'meter_reading' => '142,38',
        'photos' => [I::photo('a.jpg'), I::photo('b.png')],
    ])->assertCreated();
    I::element($this, $id, ['zone' => 'Salon', 'type' => 'Sol', 'condition' => 'new'])->assertCreated();

    expect($element->json('data'))->toMatchArray([
        'inspection_id' => $id, 'zone' => 'Cuisine', 'type' => 'Compteur d\'eau', 'condition' => 'damaged', 'comment' => 'Joint abîmé', 'meter_reading' => '142.380', 'position' => 1,
    ])->and(array_column($element->json('data.photos'), 'position'))->toBe([1, 2])
        ->and(array_keys($element->json('data')))->toBe(['id', 'inspection_id', 'zone', 'type', 'condition', 'comment', 'meter_reading', 'photos', 'position', 'created_at']);

    $photo = $element->json('data.photos.0.id');
    expect(I::envoyer($this, 'get', "/inspection-element-photos/{$photo}")->assertOk()->headers->get('Content-Type'))->toContain('image')
        ->and(DB::table('stored_files')->where('subject_type', 'tenant_space')->count())->toBe(2);

    $cloture = I::cloturer($this, $id, ['identity_photo' => I::photo('identite.jpg')])->assertOk();

    expect($cloture->json('data'))->toMatchArray([
        'status' => 'recorded', 'lock_version' => 2, 'elements_count' => 2, 'has_identity_document' => true,
        'client' => ['first_name' => 'Awa', 'last_name' => 'Diallo', 'email' => 'awa@example.test'],
    ])->and($cloture->json('data.closed_at'))->not->toBeNull()
        ->and($cloture->json('data.signatories'))->toBe([
            ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'signed', 'refusal_reason' => null],
            ['name' => 'Locataire Test', 'capacity' => 'Locataire', 'date' => '2026-11-10', 'outcome' => 'refused', 'refusal_reason' => 'Désaccord sur l\'état du parquet'],
        ])
        ->and(DB::table('stored_files')->where('subject_type', 'tenant_space')->count())->toBe(4)
        ->and(DB::table('inspections')->value('client_details'))->not->toContain('awa@example.test')
        ->and(DB::table('inspections')->value('signatories'))->not->toContain('Désaccord');

    $detail = I::envoyer($this, 'get', "/inspections/{$id}")->assertOk()->json('data');
    expect(array_column($detail['elements'], 'position'))->toBe([1, 2])
        ->and($detail['elements'][0]['photos'])->toHaveCount(2)
        ->and(I::envoyer($this, 'get', "/inspections/{$id}/document")->assertOk()->streamedContent())->toBe(W::PDF)
        ->and(T::comme($this, $this->w['moi']['user'])->getJson('/api/v1/tenant/inspections')->assertOk()->json('data'))->toBe([]);

    I::envoyer($this, 'post', "/inspections/{$id}/publish")->assertOk()->assertJsonPath('data.status', 'published')->assertJsonPath('data.lock_version', 3);
    Event::assertDispatchedTimes(InspectionPublished::class, 1);

    $vue = T::comme($this, $this->w['moi']['user'])->getJson("/api/v1/tenant/inspections/{$id}")->assertOk()->json('data');
    expect($vue['signatories'])->toBe([['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10']])
        ->and(json_encode($vue))->not->toContain('parquet')->not->toContain('awa@example.test');
    expect(W::actions())->toContain('inspections.inspection.recorded', 'inspections.element.created', 'inspections.inspection.closed', 'inspections.inspection.published');

    $audit = (string) DB::table('audit_logs')->where('action', 'inspections.inspection.closed')->value('metadata');
    expect(json_decode($audit, true))->toBe(['elements' => 2, 'signed' => 1, 'refused' => 1, 'identity_document' => true])
        ->and((string) json_encode(DB::table('audit_logs')->pluck('metadata')->all()))->not->toContain('awa@example.test')->not->toContain('Joint abîmé');
});

it('numérote les états en continu par organisation et rétro-numérote l\'ordre de création', function (): void {
    $un = I::brouillon($this)->assertCreated()->json('data.reference');
    $deux = I::brouillon($this)->assertCreated()->json('data.reference');
    $autre = T::organisation('Immo Loire');
    $bailAutre = T::locataire($autre)['lease'];
    $titulaire = LeasesContext::titulaire($autre);
    $autreRef = I::envoyer($this, 'post', "/leases/{$bailAutre->id}/inspections", ['kind' => 'entry', 'performed_on' => '2026-11-10', 'performed_by' => 'agent', 'client_id' => (string) Str::uuid7()], $titulaire, $autre)->assertCreated()->json('data.reference');

    expect([$un, $deux, $autreRef])->toBe(['INS-000001', 'INS-000002', 'INS-000001']);
});

it('rejoue un brouillon par client_id, même clôturé, et refuse un autre contenu sous la même clé', function (): void {
    $cle = (string) Str::uuid7();
    $id = I::brouillon($this, ['client_id' => $cle])->assertCreated()->json('data.id');

    I::brouillon($this, ['client_id' => $cle])->assertOk()->assertJsonPath('data.id', $id);
    I::brouillon($this, ['client_id' => $cle, 'performed_on' => '2026-11-11'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    I::brouillon($this, ['client_id' => $cle, 'file' => W::pdf()])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');

    I::element($this, $id)->assertCreated();
    I::cloturer($this, $id)->assertOk();
    I::brouillon($this, ['client_id' => $cle])->assertOk()->assertJsonPath('data.id', $id)->assertJsonPath('data.status', 'recorded');
    expect(DB::table('inspections')->count())->toBe(1)->and(DB::table('inspection_sequences')->value('last_value'))->toBe(1);
});

it('refuse des signataires sur un brouillon et accepte toujours le PDF seul, comme avant', function (): void {
    I::brouillon($this, ['signatories' => [['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10']]])->assertUnprocessable()->assertJsonValidationErrors('signatories');
    I::brouillon($this, ['notes' => str_repeat('a', 2001)])->assertUnprocessable();

    $classique = I::brouillon($this, ['file' => W::pdf('etat.pdf'), 'signatories' => [['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10']]])->assertCreated();

    expect($classique->json('data'))->toMatchArray(['status' => 'recorded', 'closed_at' => null, 'elements_count' => 0])
        ->and($classique->json('data.signatories'))->toBe([['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'signed', 'refusal_reason' => null]]);
});

it('modifie les notes d\'un brouillon sans toucher aux signataires, jusqu\'à la publication', function (): void {
    $id = I::pret($this);

    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 1, 'notes' => 'Précision ajoutée'])->assertOk()->assertJsonPath('data.notes', 'Précision ajoutée')->assertJsonPath('data.lock_version', 2);
    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 2, 'signatories' => [['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10']]])->assertUnprocessable();
    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 2, 'notes' => null])->assertOk()->assertJsonPath('data.notes', null);

    I::cloturer($this, $id, ['lock_version' => 3])->assertOk();
    I::envoyer($this, 'post', "/inspections/{$id}/publish")->assertOk();
    I::envoyer($this, 'patch', "/inspections/{$id}", ['lock_version' => 5, 'notes' => 'Trop tard'])->assertConflict()->assertJsonPath('code', 'inspection_published');
});

it('refuse de publier un état en cours de saisie', function (): void {
    $id = I::pret($this);

    I::envoyer($this, 'post', "/inspections/{$id}/publish")->assertConflict()->assertJsonPath('code', 'inspection_not_publishable')
        ->assertJsonPath('detail', 'Clôturez et signez l\'état des lieux avant de le publier.');
    I::envoyer($this, 'get', "/inspections/{$id}/document")->assertConflict()->assertJsonPath('code', 'inspection_report_unavailable');
    T::comme($this, $this->w['moi']['user'])->getJson("/api/v1/tenant/inspections/{$id}")->assertNotFound();
});

it('ferme la lecture et l\'écriture aux comptables et aux autres agences, et exige le jeton', function (): void {
    $id = I::pret($this);
    $autre = T::organisation('Immo Loire');
    $etranger = LeasesContext::titulaire($autre);

    I::envoyer($this, 'get', "/inspections/{$id}", [], $this->w['accountant'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    I::envoyer($this, 'post', "/inspections/{$id}/close", [], $this->w['accountant'])->assertForbidden();
    I::envoyer($this, 'get', "/inspections/{$id}", [], $etranger)->assertNotFound();
    I::cloturer($this, $id, [], $etranger, $autre)->assertNotFound()->assertJsonPath('code', 'inspection_not_found');
    I::element($this, $id, [], $etranger, $autre)->assertNotFound()->assertJsonPath('code', 'inspection_not_found');
    I::envoyer($this, 'post', "/inspections/{$id}/send", ['email' => 'x@example.test'], $etranger, $autre)->assertNotFound();
    I::envoyer($this, 'post', "/inspections/{$id}/publish", [], $etranger, $autre)->assertNotFound();

    auth()->forgetGuards();
    $this->getJson(I::url($this, "/inspections/{$id}"))->assertUnauthorized();
    $this->postJson(I::url($this, "/inspections/{$id}/close"))->assertUnauthorized();
});
