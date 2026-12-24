<?php

declare(strict_types=1);

use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\InterventionChecklistItem;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Maintenance\EquipmentContext as E;
use Tests\Feature\Maintenance\MaintenanceContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->scene = C::agence();
});

it('401 sans jeton sur chaque route de plan', function (): void {
    auth()->forgetGuards();
    $org = $this->scene['org'];
    $uuid = (string) Str::uuid();

    $this->getJson(C::url($org, '/maintenance-plans'))->assertUnauthorized();
    $this->getJson(C::url($org, "/maintenance-plans/{$uuid}"))->assertUnauthorized();
    $this->postJson(C::url($org, '/maintenance-plans'), [])->assertUnauthorized();
    $this->postJson(C::url($org, '/maintenance-plans/generate'))->assertUnauthorized();
    $this->postJson(C::url($org, "/maintenance-plans/{$uuid}/activate"))->assertUnauthorized();
    $this->postJson(C::url($org, "/maintenance-plans/{$uuid}/deactivate"))->assertUnauthorized();
    $this->deleteJson(C::url($org, "/maintenance-plans/{$uuid}"))->assertUnauthorized();
});

it('le comptable lit les plans sans pouvoir écrire ni générer', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $comptable = L::membre($this->scene['org'], MemberRole::Accountant);
    activerDeuxFacteurs($comptable);
    C::comme($this, $comptable);
    $org = $this->scene['org'];

    $this->getJson(C::url($org, '/maintenance-plans'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson(C::url($org, "/maintenance-plans/{$ids['plan']}"))->assertOk();
    $this->postJson(C::url($org, '/maintenance-plans'), [], ['Idempotency-Key' => 'compta-plan-12'])->assertForbidden();
    $this->postJson(C::url($org, '/maintenance-plans/generate'))->assertForbidden();
    $this->postJson(C::url($org, "/maintenance-plans/{$ids['plan']}/activate"))->assertForbidden();
    $this->postJson(C::url($org, "/maintenance-plans/{$ids['plan']}/deactivate"))->assertForbidden();
    $this->deleteJson(C::url($org, "/maintenance-plans/{$ids['plan']}"))->assertForbidden();
    expect(Intervention::query()->withoutGlobalScopes()->count())->toBe(0)
        ->and(MaintenancePlan::query()->withoutGlobalScopes()->findOrFail($ids['plan'])->is_active)->toBeTrue();
});

it('refuse le jeton d\'un autre espace : un locataire n\'entre pas dans les plans de l\'agence', function (): void {
    $ids = E::planEchu($this, $this->scene);
    C::comme($this, $this->scene['tenant']);
    $org = $this->scene['org'];

    $this->getJson(C::url($org, '/maintenance-plans'))->assertNotFound();
    $this->getJson(C::url($org, "/maintenance-plans/{$ids['plan']}"))->assertNotFound();
    $this->postJson(C::url($org, '/maintenance-plans/generate'))->assertNotFound();
    expect(Intervention::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('cloisonne par organisation : plans introuvables, rien d\'autre agence généré ni modifié', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $autre = C::agence();
    $equipementAutre = (string) E::creer($this, $autre)->assertCreated()->json('data.id');
    $org = $autre['org'];

    $this->getJson(C::url($org, "/maintenance-plans/{$ids['plan']}"))->assertNotFound()->assertJsonPath('code', 'maintenance_plan_not_found');
    $this->postJson(C::url($org, "/maintenance-plans/{$ids['plan']}/activate"))->assertNotFound();
    $this->postJson(C::url($org, "/maintenance-plans/{$ids['plan']}/deactivate"))->assertNotFound();
    $this->deleteJson(C::url($org, "/maintenance-plans/{$ids['plan']}"))->assertNotFound();
    $this->getJson(C::url($org, '/maintenance-plans'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(C::url($org, "/maintenance-plans?equipment_id={$ids['equipment']}"))->assertOk()->assertJsonCount(0, 'data');
    E::plan($this, $autre, $ids['equipment'])->assertNotFound()->assertJsonPath('code', 'equipment_not_found');
    $this->postJson(C::url($org, '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 0);

    E::plan($this, $autre, $equipementAutre, ['first_due_on' => '2026-11-18'])->assertCreated();
    $this->postJson(C::url($org, '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 1);
    expect(Intervention::query()->withoutGlobalScopes()->where('organization_id', $this->scene['org']->id)->count())->toBe(0)
        ->and(MaintenancePlan::query()->withoutGlobalScopes()->findOrFail($ids['plan'])->next_due_on->toDateString())->toBe('2026-11-18');
});

it('crée un plan actif avec sa liste de contrôle, relit fiche et liste, échéance par défaut une période plus tard', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $reponse = E::plan($this, $this->scene, $equipement)->assertCreated();
    $id = (string) $reponse->json('data.id');

    $reponse->assertJsonPath('data.reference', 'PLN-0001')
        ->assertJsonPath('data.title', 'Entretien annuel de la chaudière')
        ->assertJsonPath('data.frequency', 'annual')
        ->assertJsonPath('data.priority', 'normal')
        ->assertJsonPath('data.estimated_minutes', 90)
        ->assertJsonPath('data.is_active', true)
        ->assertJsonPath('data.is_overdue', false)
        ->assertJsonPath('data.next_due_on', '2027-11-18')
        ->assertJsonPath('data.last_run_on', null)
        ->assertJsonPath('data.assignee', null)
        ->assertJsonPath('data.equipment.id', $equipement)
        ->assertJsonPath('data.equipment.reference', 'EQP-0001')
        ->assertJsonPath('data.equipment.name', 'Chaudière gaz')
        ->assertJsonPath('data.equipment.brand', 'Saunier Duval')
        ->assertJsonPath('data.equipment.category', 'hvac')
        ->assertJsonPath('data.lock_version', 1)
        ->assertJsonCount(3, 'data.checklist')
        ->assertJsonPath('data.checklist.0.label', 'Contrôler la pression')
        ->assertJsonPath('data.checklist.0.done', false)
        ->assertJsonPath('data.checklist.2.label', 'Remettre l\'attestation');
    expect(array_keys($reponse->json('data')))->toBe(['id', 'reference', 'title', 'description', 'frequency', 'priority', 'estimated_minutes', 'is_active', 'is_overdue', 'next_due_on', 'last_run_on', 'notes', 'equipment', 'assignee', 'checklist', 'lock_version', 'created_at'])
        ->and(array_keys($reponse->json('data.checklist.0')))->toBe(['id', 'label', 'done'])
        ->and(array_keys($reponse->json('data.equipment')))->toBe(['id', 'reference', 'name', 'brand', 'category']);

    E::plan($this, $this->scene, $equipement, ['frequency' => 'monthly', 'title' => 'Contrôle mensuel', 'checklist' => []])->assertCreated()
        ->assertJsonPath('data.reference', 'PLN-0002')->assertJsonPath('data.next_due_on', '2026-12-18')->assertJsonPath('data.checklist', []);
    E::plan($this, $this->scene, $equipement, ['frequency' => 'quarterly', 'title' => 'Contrôle trimestriel', 'first_due_on' => '2026-11-18'])->assertCreated()->assertJsonPath('data.next_due_on', '2026-11-18');

    C::comme($this, $this->scene['owner']);
    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$id}"))->assertOk()->assertJsonPath('data.reference', 'PLN-0001');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans'))->assertOk()->assertJsonCount(3, 'data')->assertJsonPath('data.0.reference', 'PLN-0003');
    $this->getJson(C::url($this->scene['org'], "/maintenance-plans?equipment_id={$equipement}&per_page=2"))->assertOk()->assertJsonCount(2, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?search=mensuel'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?search=chaudi'))->assertOk()->assertJsonCount(3, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?active=0'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?active=1'))->assertOk()->assertJsonCount(3, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?active=peut-etre'))->assertUnprocessable();
});

it('désigne un responsable parmi les membres actifs seulement', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $membre = L::membre($this->scene['org'], MemberRole::Manager);
    $etranger = C::agence()['owner'];

    $reponse = E::plan($this, $this->scene, $equipement, ['assignee_user_id' => $membre->id])->assertCreated()
        ->assertJsonPath('data.assignee.id', $membre->id)->assertJsonPath('data.assignee.name', 'Marc Chevalier');
    expect($reponse->json('data.assignee'))->toHaveKeys(['id', 'name']);

    E::plan($this, $this->scene, $equipement, ['assignee_user_id' => $etranger->id])->assertUnprocessable()->assertJsonPath('code', 'maintenance_plan_assignee_invalid');
    E::plan($this, $this->scene, $equipement, ['assignee_user_id' => (string) Str::uuid()])->assertUnprocessable()->assertJsonPath('code', 'maintenance_plan_assignee_invalid');
    E::plan($this, $this->scene, $equipement, ['assignee_user_id' => $this->scene['tenant']->id])->assertUnprocessable();
    expect(MaintenancePlan::query()->withoutGlobalScopes()->count())->toBe(1);
});

it('valide le plan en liste blanche', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $creer = fn (array $surcharges) => E::plan($this, $this->scene, $equipement, $surcharges);

    $creer(['equipment_id' => null])->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    $creer(['equipment_id' => 'x'])->assertUnprocessable();
    $creer(['title' => null])->assertUnprocessable();
    $creer(['title' => 'ab'])->assertUnprocessable();
    $creer(['title' => str_repeat('a', 121)])->assertUnprocessable();
    $creer(['description' => str_repeat('a', 1001)])->assertUnprocessable();
    $creer(['frequency' => 'hebdo'])->assertUnprocessable();
    $creer(['priority' => 'critique'])->assertUnprocessable();
    $creer(['estimated_minutes' => 0])->assertUnprocessable();
    $creer(['estimated_minutes' => 1441])->assertUnprocessable();
    $creer(['notes' => str_repeat('a', 1001)])->assertUnprocessable();
    $creer(['first_due_on' => '2026-11-17'])->assertUnprocessable();
    $creer(['first_due_on' => '18/11/2026'])->assertUnprocessable();
    $creer(['checklist' => array_fill(0, 31, 'Point')])->assertUnprocessable();
    $creer(['checklist' => [str_repeat('a', 201)]])->assertUnprocessable();
    $creer(['checklist' => ['']])->assertUnprocessable();
    $creer(['checklist' => 'pas une liste'])->assertUnprocessable();
    $creer(['checklist' => array_fill(0, 30, 'Point'), 'estimated_minutes' => 1440, 'first_due_on' => '2026-11-18', 'priority' => 'urgent'])->assertCreated()->assertJsonCount(30, 'data.checklist');
    expect(MaintenancePlan::query()->withoutGlobalScopes()->count())->toBe(1);
});

it('ignore statut actif, référence, organisation, dates de passage et version envoyés par le client', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $autre = C::agence();

    $reponse = E::plan($this, $this->scene, $equipement, [
        'is_active' => false,
        'reference' => 'HACK-0001',
        'organization_id' => $autre['org']->id,
        'last_run_on' => '2026-01-01',
        'next_due_on' => '2030-01-01',
        'lock_version' => 42,
        'deleted_at' => '2026-01-01',
    ])->assertCreated();

    $reponse->assertJsonPath('data.is_active', true)->assertJsonPath('data.reference', 'PLN-0001')->assertJsonPath('data.last_run_on', null)
        ->assertJsonPath('data.next_due_on', '2027-11-18')->assertJsonPath('data.lock_version', 1);
    expect(MaintenancePlan::query()->withoutGlobalScopes()->findOrFail($reponse->json('data.id'))->organization_id)->toBe($this->scene['org']->id);
});

it('rejoue la création de plan par clé d\'idempotence', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $id = (string) E::plan($this, $this->scene, $equipement, [], 'cle-plan-0001')->assertCreated()->json('data.id');

    E::plan($this, $this->scene, $equipement, [], 'cle-plan-0001')->assertOk()->assertJsonPath('data.id', $id)->assertJsonPath('data.reference', 'PLN-0001');
    E::plan($this, $this->scene, $equipement, ['checklist' => ['Autre point']], 'cle-plan-0001')->assertConflict()->assertJsonPath('code', 'maintenance_idempotency_key_reused');
    expect(MaintenancePlan::query()->withoutGlobalScopes()->count())->toBe(1);

    $this->postJson(C::url($this->scene['org'], '/maintenance-plans'), ['equipment_id' => $equipement, 'title' => 'Sans clé'])->assertUnprocessable()->assertJsonPath('code', 'idempotency_key_required');

    $this->deleteJson(C::url($this->scene['org'], "/maintenance-plans/{$id}"))->assertNoContent();
    E::plan($this, $this->scene, $equipement, [], 'cle-plan-0001')->assertConflict()->assertJsonPath('code', 'maintenance_idempotency_key_reused');
});

it('active et désactive un plan de façon idempotente, puis le supprime logiquement', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $plan = $ids['plan'];
    $url = fn (string $suffixe = ''): string => C::url($this->scene['org'], "/maintenance-plans/{$plan}{$suffixe}");

    $this->postJson($url('/activate'))->assertOk()->assertJsonPath('data.is_active', true)->assertJsonPath('data.lock_version', 1);
    $this->postJson($url('/deactivate'))->assertOk()->assertJsonPath('data.is_active', false)->assertJsonPath('data.lock_version', 2);
    $this->postJson($url('/deactivate'))->assertOk()->assertJsonPath('data.is_active', false)->assertJsonPath('data.lock_version', 2);
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?active=0'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans?active=1'))->assertOk()->assertJsonCount(0, 'data');
    $this->postJson($url('/activate'))->assertOk()->assertJsonPath('data.is_active', true)->assertJsonPath('data.lock_version', 3);

    $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 1);
    $this->deleteJson($url())->assertNoContent();
    $this->getJson($url())->assertNotFound();
    $this->postJson($url('/activate'))->assertNotFound();
    $this->deleteJson($url())->assertNotFound();
    $this->getJson(C::url($this->scene['org'], '/maintenance-plans'))->assertOk()->assertJsonCount(0, 'data');

    $ligne = MaintenancePlan::query()->withoutGlobalScopes()->withTrashed()->findOrFail($plan);
    expect($ligne->trashed())->toBeTrue()
        ->and(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $plan)->count())->toBe(1);
    $this->getJson(C::url($this->scene['org'], '/maintenance/overview'))->assertJsonPath('data.plans.active', 0)->assertJsonPath('data.plans.inactive', 0);
    $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 0);
});

it('génère une intervention par plan échu, copie la liste de contrôle et avance le plan', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $futur = (string) E::plan($this, $this->scene, $ids['equipment'], ['title' => 'Plus tard'])->assertCreated()->json('data.id');
    $autreEquipement = (string) E::creer($this, $this->scene, ['name' => 'Robinet', 'category' => 'plumbing', 'unit_id' => null])->assertCreated()->json('data.id');
    $plomberie = (string) E::plan($this, $this->scene, $autreEquipement, ['title' => 'Détartrage', 'description' => null, 'first_due_on' => '2026-11-18', 'frequency' => 'monthly', 'checklist' => [], 'priority' => 'urgent'])->assertCreated()->json('data.id');
    $url = C::url($this->scene['org'], '/maintenance-plans/generate');

    $reponse = $this->postJson($url)->assertOk()->assertJsonPath('data.generated', 2);
    expect($reponse->json('data.interventions'))->toHaveCount(2)
        ->and(array_keys($reponse->json('data')))->toBe(['generated', 'interventions']);

    $chaudiere = Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->firstOrFail();
    expect($chaudiere->origin->value)->toBe('team')
        ->and($chaudiere->status->value)->toBe('reported')
        ->and($chaudiere->priority->value)->toBe('normal')
        ->and($chaudiere->title)->toBe('Entretien annuel de la chaudière')
        ->and($chaudiere->description)->toBe('Contrôle de la combustion et nettoyage du corps de chauffe.')
        ->and($chaudiere->equipment_id)->toBe($ids['equipment'])
        ->and($chaudiere->unit_id)->toBe($this->scene['unit']->id)
        ->and($chaudiere->property_id)->toBe($this->scene['unit']->property_id)
        ->and($chaudiere->due_on->toDateString())->toBe('2026-11-18')
        ->and($chaudiere->reported_on->toDateString())->toBe('2026-11-18')
        ->and($chaudiere->responsibility->value)->toBe('undetermined')
        ->and($chaudiere->currency)->toBe('EUR')
        ->and($chaudiere->reference)->toMatch('/^INT-2026-\d{4}$/')
        ->and($chaudiere->nature_term_id)->toBe(C::nature('heating'))
        ->and($chaudiere->lease_id)->toBeNull()
        ->and($chaudiere->created_by_user_id)->toBe($this->scene['owner']->id);

    $eau = Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $plomberie)->firstOrFail();
    expect($eau->priority->value)->toBe('urgent')
        ->and($eau->nature_term_id)->toBe(C::nature('plumbing'))
        ->and($eau->unit_id)->toBeNull()
        ->and($eau->property_id)->toBe($this->scene['unit']->property_id)
        ->and($eau->description)->toBe('Détartrage')
        ->and(InterventionChecklistItem::query()->withoutGlobalScopes()->where('intervention_id', $eau->id)->count())->toBe(0);

    $points = InterventionChecklistItem::query()->withoutGlobalScopes()->where('intervention_id', $chaudiere->id)->orderBy('position')->get();
    expect($points->pluck('label')->all())->toBe(['Contrôler la pression', 'Nettoyer le brûleur', 'Remettre l\'attestation'])
        ->and($points->pluck('position')->all())->toBe([1, 2, 3])
        ->and($points->pluck('done')->unique()->all())->toBe([false])
        ->and($points->first()->organization_id)->toBe($this->scene['org']->id);

    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$ids['plan']}"))->assertOk()->assertJsonPath('data.last_run_on', '2026-11-18')->assertJsonPath('data.next_due_on', '2027-11-18')->assertJsonPath('data.lock_version', 2);
    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$plomberie}"))->assertOk()->assertJsonPath('data.next_due_on', '2026-12-18');
    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$futur}"))->assertOk()->assertJsonPath('data.last_run_on', null);

    $fiche = $this->getJson(C::url($this->scene['org'], "/interventions/{$chaudiere->id}"))->assertOk()
        ->assertJsonPath('data.equipment_id', $ids['equipment'])
        ->assertJsonPath('data.maintenance_plan_id', $ids['plan'])
        ->assertJsonPath('data.started_on', null)
        ->assertJsonPath('data.due_on', '2026-11-18')
        ->assertJsonPath('data.equipment.id', $ids['equipment'])
        ->assertJsonPath('data.equipment.reference', 'EQP-0001')
        ->assertJsonPath('data.equipment.name', 'Chaudière gaz')
        ->assertJsonPath('data.equipment.category', 'hvac')
        ->assertJsonCount(3, 'data.checklist')
        ->assertJsonPath('data.checklist.1.label', 'Nettoyer le brûleur')
        ->assertJsonPath('data.checklist.1.done', false)
        ->assertJsonPath('data.checklist.1.position', 2);
    expect(array_keys($fiche->json('data.equipment')))->toBe(['id', 'reference', 'name', 'category'])
        ->and(array_keys($fiche->json('data.checklist.0')))->toBe(['id', 'label', 'done', 'position'])
        ->and(collect($fiche->json('data.events'))->pluck('text')->all())->toContain('Intervention générée par le plan PLN-0001.');

    $liste = $this->getJson(C::url($this->scene['org'], '/interventions'))->assertOk();
    expect(collect($liste->json('data'))->pluck('maintenance_plan_id')->filter()->sort()->values()->all())->toBe(collect([$ids['plan'], $plomberie])->sort()->values()->all())
        ->and($liste->json('data.0'))->not->toHaveKey('checklist')->not->toHaveKey('equipment');

    $this->getJson(C::url($this->scene['org'], "/equipment/{$ids['equipment']}"))->assertOk()
        ->assertJsonPath('data.interventions.0.id', $chaudiere->id)
        ->assertJsonPath('data.interventions.0.reference', $chaudiere->reference)
        ->assertJsonPath('data.interventions.0.status', 'reported')
        ->assertJsonPath('data.interventions.0.due_on', '2026-11-18')
        ->assertJsonPath('data.interventions.0.reported_on', '2026-11-18')
        ->assertJsonPath('data.next_maintenance_on', '2027-11-18');
});

it('rejoue la génération sans doublon, et n\'en crée pas tant que l\'intervention du plan reste ouverte', function (): void {
    $ids = E::planEchu($this, $this->scene, ['frequency' => 'weekly']);
    $url = C::url($this->scene['org'], '/maintenance-plans/generate');

    $premiere = $this->postJson($url)->assertOk()->assertJsonPath('data.generated', 1);
    $this->postJson($url)->assertOk()->assertJsonPath('data.generated', 0)->assertJsonPath('data.interventions', []);
    expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->count())->toBe(1);

    $this->travelTo(CarbonImmutable::parse('2026-12-30 10:00:00'));
    C::comme($this, $this->scene['owner']);
    $this->postJson($url)->assertOk()->assertJsonPath('data.generated', 0);
    expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->count())->toBe(1);

    $id = (string) $premiere->json('data.interventions.0');
    $this->postJson(C::url($this->scene['org'], "/interventions/{$id}/cancel"), ['lock_version' => 1])->assertOk()->assertJsonPath('data.status', 'cancelled');
    $this->postJson($url)->assertOk()->assertJsonPath('data.generated', 1);
    expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->count())->toBe(2);
    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$ids['plan']}"))->assertOk()->assertJsonPath('data.last_run_on', '2026-12-30')->assertJsonPath('data.next_due_on', '2027-01-06');
});

it('avance le plan au-delà d\'aujourd\'hui même après un long retard, sans passer par les dates intermédiaires', function (): void {
    $ids = E::planEchu($this, $this->scene, ['frequency' => 'weekly']);
    $this->travelTo(CarbonImmutable::parse('2027-02-20 10:00:00'));
    C::comme($this, $this->scene['owner']);

    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$ids['plan']}"))->assertOk()->assertJsonPath('data.is_overdue', true);
    $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 1);

    $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$ids['plan']}"))->assertOk()
        ->assertJsonPath('data.next_due_on', '2027-02-24')
        ->assertJsonPath('data.last_run_on', '2027-02-20')
        ->assertJsonPath('data.is_overdue', false);
    expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->firstOrFail()->due_on->toDateString())->toBe('2026-11-18');
});

it('ne génère rien pour un plan inactif, supprimé ou pas encore échu', function (): void {
    $actif = E::planEchu($this, $this->scene);
    $equipement = $actif['equipment'];
    $inactif = (string) E::plan($this, $this->scene, $equipement, ['first_due_on' => '2026-11-18', 'title' => 'Inactif'])->assertCreated()->json('data.id');
    $supprime = (string) E::plan($this, $this->scene, $equipement, ['first_due_on' => '2026-11-18', 'title' => 'Supprimé'])->assertCreated()->json('data.id');
    E::plan($this, $this->scene, $equipement, ['first_due_on' => '2026-11-19', 'title' => 'Demain'])->assertCreated();
    $this->postJson(C::url($this->scene['org'], "/maintenance-plans/{$inactif}/deactivate"))->assertOk();
    $this->deleteJson(C::url($this->scene['org'], "/maintenance-plans/{$supprime}"))->assertNoContent();

    $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 1);
    expect(Intervention::query()->withoutGlobalScopes()->pluck('maintenance_plan_id')->all())->toBe([$actif['plan']]);
});

it('rejoue la génération par clé d\'idempotence : même réponse, sans second passage', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $url = C::url($this->scene['org'], '/maintenance-plans/generate');

    $premiere = $this->postJson($url, [], ['Idempotency-Key' => 'generation-0001'])->assertOk()->assertJsonPath('data.generated', 1);
    $this->postJson($url, [], ['Idempotency-Key' => 'generation-0001'])->assertOk()->assertExactJson($premiere->json());
    $this->postJson($url, [], ['Idempotency-Key' => 'generation-0002'])->assertOk()->assertJsonPath('data.generated', 0);
    $this->postJson($url, [], ['Idempotency-Key' => 'court'])->assertUnprocessable()->assertJsonPath('code', 'idempotency_key_required');
    expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->count())->toBe(1);
});

it('la liste de contrôle du plan reflète la dernière intervention générée', function (): void {
    $ids = E::planEchu($this, $this->scene);
    $generee = (string) $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->json('data.interventions.0');
    $fiche = $this->getJson(C::url($this->scene['org'], "/interventions/{$generee}"))->assertOk();
    $point = (string) $fiche->json('data.checklist.1.id');

    $this->patchJson(C::url($this->scene['org'], "/interventions/{$generee}/checklist/{$point}"), ['done' => true])->assertOk();

    $plan = $this->getJson(C::url($this->scene['org'], "/maintenance-plans/{$ids['plan']}"))->assertOk();
    expect(collect($plan->json('data.checklist'))->pluck('done')->all())->toBe([false, true, false]);
    $liste = $this->getJson(C::url($this->scene['org'], '/maintenance-plans'))->assertOk();
    expect(collect($liste->json('data.0.checklist'))->pluck('done')->all())->toBe([false, true, false]);
});

it('la génération choisit la nature d\'après la catégorie de l\'équipement, « autre » à défaut', function (): void {
    foreach (['electrical' => 'electrical', 'plumbing' => 'plumbing', 'hvac' => 'heating', 'elevator' => 'other', 'appliance' => 'other'] as $categorie => $nature) {
        $ids = E::planEchu($this, $this->scene, ['title' => "Plan {$categorie}"], $categorie);
        $this->postJson(C::url($this->scene['org'], '/maintenance-plans/generate'))->assertOk()->assertJsonPath('data.generated', 1);

        expect(Intervention::query()->withoutGlobalScopes()->where('maintenance_plan_id', $ids['plan'])->firstOrFail()->nature_term_id)->toBe(C::nature($nature), $categorie);
    }
});

it('le prochain passage d\'un équipement est la plus proche échéance de ses plans actifs', function (): void {
    $equipement = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    E::plan($this, $this->scene, $equipement, ['first_due_on' => '2027-03-01'])->assertCreated();
    $proche = (string) E::plan($this, $this->scene, $equipement, ['first_due_on' => '2026-12-01'])->assertCreated()->json('data.id');

    $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertOk()->assertJsonPath('data.next_maintenance_on', '2026-12-01');
    $this->postJson(C::url($this->scene['org'], "/maintenance-plans/{$proche}/deactivate"))->assertOk();
    $this->getJson(C::url($this->scene['org'], "/equipment/{$equipement}"))->assertOk()->assertJsonPath('data.next_maintenance_on', '2027-03-01');
    $this->getJson(C::url($this->scene['org'], '/equipment'))->assertOk()->assertJsonPath('data.0.next_maintenance_on', '2027-03-01');
});
