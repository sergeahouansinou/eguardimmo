<?php

declare(strict_types=1);

use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\InterventionChecklistItem;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Maintenance\EquipmentContext as E;
use Tests\Feature\Maintenance\MaintenanceContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->scene = C::agence();
});

/**
 * @param  array<string, mixed>  $scene
 * @return array{intervention: string, items: list<string>, equipment: string, plan: string}
 */
function interventionAvecListe(object $test, array $scene): array
{
    $ids = E::planEchu($test, $scene);
    $id = (string) $test->postJson(C::url($scene['org'], '/maintenance-plans/generate'))->assertOk()->json('data.interventions.0');
    $fiche = $test->getJson(C::url($scene['org'], "/interventions/{$id}"))->assertOk();

    return ['intervention' => $id, 'items' => array_map(strval(...), array_column($fiche->json('data.checklist'), 'id')), ...$ids];
}

it('401 sans jeton, 403 au comptable, 404 au locataire sur démarrage et liste de contrôle', function (): void {
    $org = $this->scene['org'];
    $uuid = (string) Str::uuid();
    $cas = interventionAvecListe($this, $this->scene);
    $demarrer = C::url($org, "/interventions/{$cas['intervention']}/start");
    $cocher = C::url($org, "/interventions/{$cas['intervention']}/checklist/{$cas['items'][0]}");

    auth()->forgetGuards();
    $this->postJson(C::url($org, "/interventions/{$uuid}/start"), ['lock_version' => 1])->assertUnauthorized();
    $this->patchJson(C::url($org, "/interventions/{$uuid}/checklist/{$uuid}"), ['done' => true])->assertUnauthorized();

    $comptable = L::membre($org, MemberRole::Accountant);
    activerDeuxFacteurs($comptable);
    C::comme($this, $comptable);
    $this->postJson($demarrer, ['lock_version' => 1])->assertForbidden();
    $this->patchJson($cocher, ['done' => true])->assertForbidden();
    $this->getJson(C::url($org, "/interventions/{$cas['intervention']}"))->assertOk()->assertJsonPath('data.checklist.0.done', false);

    C::comme($this, $this->scene['tenant']);
    $this->postJson($demarrer, ['lock_version' => 1])->assertNotFound();
    $this->patchJson($cocher, ['done' => true])->assertNotFound();
    expect(InterventionChecklistItem::query()->withoutGlobalScopes()->where('done', true)->count())->toBe(0);
});

it('cloisonne par organisation : démarrage et cases d\'une autre agence introuvables', function (): void {
    $cas = interventionAvecListe($this, $this->scene);
    $autre = C::agence();
    C::comme($this, $autre['owner']);
    $org = $autre['org'];

    $this->postJson(C::url($org, "/interventions/{$cas['intervention']}/start"), ['lock_version' => 1])->assertNotFound()->assertJsonPath('code', 'intervention_not_found');
    $this->patchJson(C::url($org, "/interventions/{$cas['intervention']}/checklist/{$cas['items'][0]}"), ['done' => true])->assertNotFound();
    expect(InterventionChecklistItem::query()->withoutGlobalScopes()->where('done', true)->count())->toBe(0);

    $propre = interventionAvecListe($this, $autre);
    $this->patchJson(C::url($org, "/interventions/{$propre['intervention']}/checklist/{$cas['items'][0]}"), ['done' => true])->assertNotFound()->assertJsonPath('code', 'intervention_checklist_item_not_found');
    $this->patchJson(C::url($this->scene['org'], "/interventions/{$cas['intervention']}/checklist/{$propre['items'][0]}"), ['done' => true])->assertNotFound();
});

it('démarre les travaux : planifiée vers en cours, date de début, chronologie et version', function (): void {
    $id = E::planifiee($this, $this->scene);
    $url = C::url($this->scene['org'], "/interventions/{$id}/start");
    $version = Intervention::query()->withoutGlobalScopes()->findOrFail($id)->lock_version;

    $this->postJson($url)->assertUnprocessable();
    $this->postJson($url, ['lock_version' => $version + 1])->assertConflict()->assertJsonPath('code', 'intervention_stale_version');
    $reponse = $this->postJson($url, ['lock_version' => $version])->assertOk()
        ->assertJsonPath('data.status', 'in_progress')
        ->assertJsonPath('data.started_on', '2026-11-18')
        ->assertJsonPath('data.lock_version', $version + 1);
    expect(collect($reponse->json('data.events'))->pluck('text')->all())->toContain('Travaux démarrés.')
        ->and(collect($reponse->json('data.events'))->last())->toMatchArray(['text' => 'Travaux démarrés.']);

    $this->postJson($url, ['lock_version' => $version + 1])->assertConflict()->assertJsonPath('code', 'intervention_transition_invalid');
    $this->postJson(C::url($this->scene['org'], "/interventions/{$id}/complete"), ['lock_version' => $version + 1, 'completed_on' => '2026-11-18', 'note' => 'Travaux terminés.'])->assertOk()
        ->assertJsonPath('data.status', 'completed')->assertJsonPath('data.started_on', '2026-11-18');
});

it('refuse de démarrer une intervention qui n\'est pas planifiée', function (): void {
    $id = C::enDevis($this, $this->scene);
    $version = Intervention::query()->withoutGlobalScopes()->findOrFail($id)->lock_version;

    $this->postJson(C::url($this->scene['org'], "/interventions/{$id}/start"), ['lock_version' => $version])->assertConflict()->assertJsonPath('code', 'intervention_transition_invalid');
    expect(Intervention::query()->withoutGlobalScopes()->findOrFail($id)->started_on)->toBeNull();
});

it('coche et décoche un point sans toucher à la version de l\'intervention', function (): void {
    $cas = interventionAvecListe($this, $this->scene);
    $version = Intervention::query()->withoutGlobalScopes()->findOrFail($cas['intervention'])->lock_version;
    $url = fn (int $rang): string => C::url($this->scene['org'], "/interventions/{$cas['intervention']}/checklist/{$cas['items'][$rang]}");

    $reponse = $this->patchJson($url(1), ['done' => true])->assertOk()
        ->assertJsonPath('data.id', $cas['items'][1])
        ->assertJsonPath('data.label', 'Nettoyer le brûleur')
        ->assertJsonPath('data.done', true)
        ->assertJsonPath('data.position', 2);
    expect(array_keys($reponse->json('data')))->toBe(['id', 'label', 'done', 'position']);

    $ligne = InterventionChecklistItem::query()->withoutGlobalScopes()->findOrFail($cas['items'][1]);
    expect($ligne->done)->toBeTrue()
        ->and($ligne->done_at?->toDateString())->toBe('2026-11-18')
        ->and($ligne->done_by_user_id)->toBe($this->scene['owner']->id)
        ->and(Intervention::query()->withoutGlobalScopes()->findOrFail($cas['intervention'])->lock_version)->toBe($version);

    $this->patchJson($url(1), ['done' => true])->assertOk()->assertJsonPath('data.done', true);
    $this->getJson(C::url($this->scene['org'], "/interventions/{$cas['intervention']}"))->assertOk()
        ->assertJsonPath('data.checklist.0.done', false)->assertJsonPath('data.checklist.1.done', true)->assertJsonPath('data.checklist.2.done', false);

    $this->patchJson($url(1), ['done' => false])->assertOk()->assertJsonPath('data.done', false);
    $ligne->refresh();
    expect($ligne->done)->toBeFalse()->and($ligne->done_at)->toBeNull()->and($ligne->done_by_user_id)->toBeNull();

    $this->patchJson($url(0), [])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    $this->patchJson($url(0), ['done' => 'peut-être'])->assertUnprocessable();
    $this->patchJson(C::url($this->scene['org'], "/interventions/{$cas['intervention']}/checklist/".Str::uuid()), ['done' => true])->assertNotFound()->assertJsonPath('code', 'intervention_checklist_item_not_found');
    $this->patchJson(C::url($this->scene['org'], '/interventions/'.Str::uuid()."/checklist/{$cas['items'][0]}"), ['done' => true])->assertNotFound()->assertJsonPath('code', 'intervention_not_found');
});

it('refuse de cocher un point d\'une intervention terminale', function (): void {
    $cas = interventionAvecListe($this, $this->scene);
    $url = C::url($this->scene['org'], "/interventions/{$cas['intervention']}/checklist/{$cas['items'][0]}");
    $this->patchJson($url, ['done' => true])->assertOk();

    $this->postJson(C::url($this->scene['org'], "/interventions/{$cas['intervention']}/cancel"), ['lock_version' => 1])->assertOk()->assertJsonPath('data.status', 'cancelled');
    $this->patchJson($url, ['done' => false])->assertConflict()->assertJsonPath('code', 'intervention_transition_invalid');
    expect(InterventionChecklistItem::query()->withoutGlobalScopes()->findOrFail($cas['items'][0])->done)->toBeTrue();
});

it('crée une intervention pour un équipement : fiche liée, échéance, empreinte d\'idempotence étendue', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $url = C::url($this->scene['org'], '/interventions');
    $corps = ['unit_id' => $this->scene['unit']->id, 'nature_term_id' => C::nature('heating'), 'title' => 'Chaudière en panne', 'description' => 'Plus d\'eau chaude.', 'equipment_id' => $equipement, 'due_on' => '2026-11-25'];

    $reponse = $this->postJson($url, $corps, ['Idempotency-Key' => 'equip-interv-0001'])->assertCreated()
        ->assertJsonPath('data.equipment_id', $equipement)
        ->assertJsonPath('data.equipment.name', 'Chaudière gaz')
        ->assertJsonPath('data.maintenance_plan_id', null)
        ->assertJsonPath('data.due_on', '2026-11-25')
        ->assertJsonPath('data.checklist', []);
    $this->postJson($url, $corps, ['Idempotency-Key' => 'equip-interv-0001'])->assertOk()->assertJsonPath('data.id', $reponse->json('data.id'));
    $this->postJson($url, [...$corps, 'due_on' => '2026-11-26'], ['Idempotency-Key' => 'equip-interv-0001'])->assertConflict()->assertJsonPath('code', 'maintenance_idempotency_key_reused');
    $this->postJson($url, [...$corps, 'equipment_id' => null], ['Idempotency-Key' => 'equip-interv-0001'])->assertConflict();

    $sansLot = $this->postJson($url, ['nature_term_id' => C::nature('heating'), 'title' => 'Chaudière : fuite', 'description' => 'Fuite visible.', 'equipment_id' => $equipement], ['Idempotency-Key' => 'equip-interv-0002'])->assertCreated();
    expect($sansLot->json('data.unit_id'))->toBe($this->scene['unit']->id)->and($sansLot->json('data.property_id'))->toBe($this->scene['unit']->property_id);

    $liste = $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertOk();
    expect($liste->json('data.interventions'))->toHaveCount(2);
});

it('valide l\'équipement et l\'échéance d\'une intervention créée par l\'équipe', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $autre = C::agence();
    $equipementAutre = (string) E::creer($this, $autre)->assertCreated()->json('data.id');
    $autreLot = L::lot($this->scene['org']);
    C::comme($this, $this->scene['owner']);
    $url = C::url($this->scene['org'], '/interventions');
    $creer = fn (array $surcharges) => $this->postJson($url, ['unit_id' => $this->scene['unit']->id, 'nature_term_id' => C::nature(), 'title' => 'Fuite', 'description' => 'Fuite d\'eau.', ...$surcharges], ['Idempotency-Key' => 'valid-'.bin2hex(random_bytes(5))]);

    $creer(['equipment_id' => $equipementAutre])->assertNotFound()->assertJsonPath('code', 'equipment_not_found');
    $creer(['equipment_id' => (string) Str::uuid()])->assertNotFound();
    $creer(['equipment_id' => 'x'])->assertUnprocessable();
    $creer(['equipment_id' => $equipement, 'unit_id' => $autreLot->id])->assertUnprocessable()->assertJsonPath('code', 'equipment_placement_invalid');
    $creer(['due_on' => '2026-11-17'])->assertUnprocessable();
    $creer(['due_on' => 'demain'])->assertUnprocessable();
    $creer(['due_on' => '2026-11-18'])->assertCreated()->assertJsonPath('data.due_on', '2026-11-18')->assertJsonPath('data.equipment', null)->assertJsonPath('data.equipment_id', null);
    expect(Intervention::query()->withoutGlobalScopes()->count())->toBe(1);
});

it('la dernière intervention terminée d\'un équipement date son dernier entretien', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertJsonPath('data.last_maintenance_on', null);

    $premiere = E::planifiee($this, $this->scene, $equipement);
    $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertJsonPath('data.last_maintenance_on', null);

    $version = Intervention::query()->withoutGlobalScopes()->findOrFail($premiere)->lock_version;
    $this->postJson(C::url($this->scene['org'], "/interventions/{$premiere}/start"), ['lock_version' => $version])->assertOk();
    $this->postJson(C::url($this->scene['org'], "/interventions/{$premiere}/complete"), ['lock_version' => $version + 1, 'completed_on' => '2026-11-18', 'note' => 'Entretien réalisé.'])->assertOk();

    $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertOk()
        ->assertJsonPath('data.last_maintenance_on', '2026-11-18')->assertJsonPath('data.interventions.0.status', 'completed');
    $this->getJson(C::url($this->scene['org'], '/equipment'))->assertOk()->assertJsonPath('data.0.last_maintenance_on', '2026-11-18');
});
