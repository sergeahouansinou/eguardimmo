<?php

declare(strict_types=1);

use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Models\Intervention;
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

it('401 sans jeton sur chaque route d\'équipement', function (): void {
    auth()->forgetGuards();
    $org = $this->scene['org'];
    $uuid = (string) Str::uuid();

    $this->getJson(C::url($org, '/equipment'))->assertUnauthorized();
    $this->getJson(C::url($org, "/equipment/{$uuid}"))->assertUnauthorized();
    $this->postJson(C::url($org, '/equipment'), [])->assertUnauthorized();
    $this->postJson(C::url($org, "/equipment/{$uuid}/status"), ['status' => 'needs_maintenance'])->assertUnauthorized();
    $this->getJson(C::url($org, '/maintenance/overview'))->assertUnauthorized();
});

it('le comptable lit les équipements sans pouvoir écrire', function (): void {
    $id = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $comptable = L::membre($this->scene['org'], MemberRole::Accountant);
    activerDeuxFacteurs($comptable);
    C::comme($this, $comptable);
    $org = $this->scene['org'];

    $this->getJson(C::url($org, '/equipment'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson(C::url($org, "/equipment/{$id}"))->assertOk();
    $this->getJson(C::url($org, '/maintenance/overview'))->assertOk();
    $this->postJson(C::url($org, '/equipment'), ['property_id' => $this->scene['unit']->property_id, 'name' => 'Pompe'], ['Idempotency-Key' => str_repeat('c', 16)])->assertForbidden();
    $this->postJson(C::url($org, "/equipment/{$id}/status"), ['status' => 'needs_maintenance'])->assertForbidden();
    expect(Equipment::query()->withoutGlobalScopes()->count())->toBe(1);
});

it('refuse le jeton d\'un autre espace : un locataire n\'entre pas dans les équipements de l\'agence', function (): void {
    $id = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    C::comme($this, $this->scene['tenant']);
    $org = $this->scene['org'];

    $this->getJson(C::url($org, '/equipment'))->assertNotFound();
    $this->getJson(C::url($org, "/equipment/{$id}"))->assertNotFound();
    $this->postJson(C::url($org, '/equipment'), ['property_id' => $this->scene['unit']->property_id, 'name' => 'Pompe'], ['Idempotency-Key' => str_repeat('l', 16)])->assertNotFound();
    $this->getJson(C::url($org, '/maintenance/overview'))->assertNotFound();
});

it('cloisonne par organisation : l\'équipement d\'une autre agence reste introuvable', function (): void {
    $id = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $autre = C::agence();
    C::comme($this, $autre['owner']);

    $this->getJson(C::url($autre['org'], "/equipment/{$id}"))->assertNotFound()->assertJsonPath('code', 'equipment_not_found');
    $this->postJson(C::url($autre['org'], "/equipment/{$id}/status"), ['status' => 'needs_maintenance'])->assertNotFound();
    $this->getJson(C::url($autre['org'], '/equipment'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(C::url($autre['org'], '/equipment?search=chaudi'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(C::url($autre['org'], '/maintenance/overview'))->assertOk()->assertJsonPath('data.equipment.total', 0);

    C::comme($this, $this->scene['owner']);
    $this->getJson(C::url($this->scene['org'], "/equipment/{$id}"))->assertOk();
    expect(Equipment::query()->withoutGlobalScopes()->findOrFail($id)->status->value)->toBe('operational');
});

it('crée un équipement, relit la fiche et la liste, avec une référence continue par organisation', function (): void {
    $reponse = E::creer($this, $this->scene)->assertCreated();
    $id = (string) $reponse->json('data.id');

    $reponse->assertJsonPath('data.reference', 'EQP-0001')
        ->assertJsonPath('data.name', 'Chaudière gaz')
        ->assertJsonPath('data.brand', 'Saunier Duval')
        ->assertJsonPath('data.model', 'ThemaFast F25')
        ->assertJsonPath('data.serial_number', 'SD-2024-0042')
        ->assertJsonPath('data.category', 'hvac')
        ->assertJsonPath('data.status', 'operational')
        ->assertJsonPath('data.property.id', $this->scene['unit']->property_id)
        ->assertJsonPath('data.unit.id', $this->scene['unit']->id)
        ->assertJsonPath('data.unit.reference', $this->scene['unit']->reference)
        ->assertJsonPath('data.installed_on', '2024-03-01')
        ->assertJsonPath('data.warranty_ends_on', '2026-03-01')
        ->assertJsonPath('data.last_maintenance_on', null)
        ->assertJsonPath('data.next_maintenance_on', null)
        ->assertJsonPath('data.lock_version', 1)
        ->assertJsonPath('data.interventions', []);
    expect($reponse->json('data.property.name'))->toBeString()->not->toBe('')
        ->and($reponse->json('data.unit.property_name'))->toBe($reponse->json('data.property.name'))
        ->and(array_keys($reponse->json('data')))->toBe(['id', 'reference', 'name', 'brand', 'model', 'serial_number', 'category', 'status', 'property', 'unit', 'installed_on', 'warranty_ends_on', 'last_maintenance_on', 'next_maintenance_on', 'notes', 'lock_version', 'created_at', 'interventions']);

    E::creer($this, $this->scene, ['name' => 'Ascenseur', 'category' => 'elevator', 'unit_id' => null])->assertCreated()->assertJsonPath('data.reference', 'EQP-0002')->assertJsonPath('data.unit', null);

    $autre = C::agence();
    E::creer($this, $autre, ['name' => 'Autre'])->assertCreated()->assertJsonPath('data.reference', 'EQP-0001');

    C::comme($this, $this->scene['owner']);
    $this->getJson(C::url($this->scene['org'], "/equipment/{$id}"))->assertOk()->assertJsonPath('data.reference', 'EQP-0001');
    $liste = $this->getJson(C::url($this->scene['org'], '/equipment'))->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('data.0.reference', 'EQP-0002');
    expect($liste->json('data.1'))->not->toHaveKey('interventions')
        ->and($liste->json('meta'))->toHaveKey('next_cursor');
});

it('filtre la liste par statut, catégorie et recherche, et la pagine par curseur', function (): void {
    $a = (string) E::creer($this, $this->scene, ['name' => 'Chaudière gaz', 'brand' => 'Saunier Duval'])->assertCreated()->json('data.id');
    E::creer($this, $this->scene, ['name' => 'Ascenseur', 'brand' => 'Otis', 'category' => 'elevator', 'serial_number' => null])->assertCreated();
    E::creer($this, $this->scene, ['name' => 'Robinet', 'brand' => 'Grohe', 'category' => 'plumbing'])->assertCreated();
    C::comme($this, $this->scene['owner']);
    $this->postJson(C::url($this->scene['org'], "/equipment/{$a}/status"), ['status' => 'needs_maintenance'])->assertOk();
    $url = fn (string $requete): string => C::url($this->scene['org'], "/equipment?{$requete}");

    $this->getJson($url('status=needs_maintenance'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $a);
    $this->getJson($url('status=operational'))->assertOk()->assertJsonCount(2, 'data');
    $this->getJson($url('category=elevator'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Ascenseur');
    $this->getJson($url('search=otis'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Ascenseur');
    $this->getJson($url('search=EQP-0003'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Robinet');
    $this->getJson($url('search=chaud'))->assertOk()->assertJsonCount(1, 'data');
    $this->getJson($url('search=100%25'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson($url('status=inconnu'))->assertUnprocessable();
    $this->getJson($url('category=inconnue'))->assertUnprocessable();
    $this->getJson($url('cursor=invalide'))->assertUnprocessable();

    $premiere = $this->getJson($url('per_page=2'))->assertOk()->assertJsonCount(2, 'data');
    $curseur = (string) $premiere->json('meta.next_cursor');
    expect($curseur)->not->toBe('');
    $seconde = $this->getJson($url('per_page=2&cursor='.urlencode($curseur)))->assertOk()->assertJsonCount(1, 'data');
    expect($seconde->json('meta.next_cursor'))->toBeNull()
        ->and(collect([...$premiere->json('data'), ...$seconde->json('data')])->pluck('id')->unique()->count())->toBe(3);
});

it('fait vivre le statut selon les transitions autorisées, avec verrou optimiste facultatif', function (): void {
    $id = (string) E::creer($this, $this->scene)->assertCreated()->json('data.id');
    $url = C::url($this->scene['org'], "/equipment/{$id}/status");

    $this->postJson($url, ['status' => 'needs_maintenance', 'lock_version' => 1])->assertOk()
        ->assertJsonPath('data.status', 'needs_maintenance')->assertJsonPath('data.lock_version', 2);
    $this->postJson($url, ['status' => 'needs_maintenance'])->assertConflict()->assertJsonPath('code', 'equipment_transition_invalid');
    $this->postJson($url, ['status' => 'under_repair', 'lock_version' => 1])->assertConflict()->assertJsonPath('code', 'equipment_stale_version');
    $this->postJson($url, ['status' => 'under_repair', 'lock_version' => 2])->assertOk()->assertJsonPath('data.status', 'under_repair')->assertJsonPath('data.lock_version', 3);
    $this->postJson($url, ['status' => 'needs_maintenance'])->assertConflict()->assertJsonPath('code', 'equipment_transition_invalid');
    $this->postJson($url, ['status' => 'out_of_service'])->assertOk()->assertJsonPath('data.status', 'out_of_service');
    $this->postJson($url, ['status' => 'under_repair'])->assertConflict();
    $this->postJson($url, ['status' => 'operational'])->assertOk()->assertJsonPath('data.status', 'operational')->assertJsonPath('data.lock_version', 5);
    $this->postJson($url, ['status' => 'under_repair'])->assertConflict()->assertJsonPath('code', 'equipment_transition_invalid');
    $this->postJson($url, ['status' => 'cassé'])->assertUnprocessable();
    $this->postJson($url, [])->assertUnprocessable();
    $this->postJson($url, ['status' => 'operational', 'lock_version' => 0])->assertUnprocessable();
    $this->postJson(C::url($this->scene['org'], '/equipment/'.Str::uuid().'/status'), ['status' => 'needs_maintenance'])->assertNotFound();
    $this->postJson(C::url($this->scene['org'], '/equipment/pas-un-uuid/status'), ['status' => 'needs_maintenance'])->assertNotFound();
});

it('rejoue la création par clé d\'idempotence : même ressource, jamais de doublon, conflit si le contenu change', function (): void {
    $premiere = E::creer($this, $this->scene, [], 'cle-equipement-1')->assertCreated();
    $id = (string) $premiere->json('data.id');

    E::creer($this, $this->scene, [], 'cle-equipement-1')->assertOk()->assertJsonPath('data.id', $id)->assertJsonPath('data.reference', 'EQP-0001');
    E::creer($this, $this->scene, ['name' => 'Autre nom'], 'cle-equipement-1')->assertConflict()->assertJsonPath('code', 'maintenance_idempotency_key_reused');
    E::creer($this, $this->scene, ['notes' => null], 'cle-equipement-1')->assertConflict();
    expect(Equipment::query()->withoutGlobalScopes()->count())->toBe(1);

    $sansCle = $this->postJson(C::url($this->scene['org'], '/equipment'), ['property_id' => $this->scene['unit']->property_id, 'name' => 'Pompe']);
    $sansCle->assertUnprocessable()->assertJsonPath('code', 'idempotency_key_required');
    $this->postJson(C::url($this->scene['org'], '/equipment'), ['property_id' => $this->scene['unit']->property_id, 'name' => 'Pompe'], ['Idempotency-Key' => 'court'])->assertUnprocessable()->assertJsonPath('code', 'idempotency_key_required');

    $autreCompte = L::membre($this->scene['org'], MemberRole::Manager);
    activerDeuxFacteurs($autreCompte);
    C::comme($this, $autreCompte);
    $this->postJson(C::url($this->scene['org'], '/equipment'), ['property_id' => $this->scene['unit']->property_id, 'unit_id' => $this->scene['unit']->id, 'name' => 'Chaudière gaz', 'brand' => 'Saunier Duval', 'model' => 'ThemaFast F25',
        'serial_number' => 'SD-2024-0042', 'category' => 'hvac', 'installed_on' => '2024-03-01', 'warranty_ends_on' => '2026-03-01', 'notes' => 'Entretien annuel obligatoire.'], ['Idempotency-Key' => 'cle-equipement-1'])
        ->assertCreated()->assertJsonPath('data.reference', 'EQP-0002');
});

it('ignore statut, référence, organisation et version envoyés par le client', function (): void {
    $autre = C::agence();
    $idClient = (string) Str::uuid();
    $reponse = E::creer($this, $this->scene, [
        'status' => 'out_of_service',
        'reference' => 'HACK-0001',
        'organization_id' => $autre['org']->id,
        'lock_version' => 99,
        'id' => $idClient,
        'created_by_user_id' => (string) Str::uuid(),
    ])->assertCreated();

    $reponse->assertJsonPath('data.status', 'operational')->assertJsonPath('data.reference', 'EQP-0001')->assertJsonPath('data.lock_version', 1);
    $equipement = Equipment::query()->withoutGlobalScopes()->findOrFail($reponse->json('data.id'));
    expect($equipement->organization_id)->toBe($this->scene['org']->id)
        ->and($equipement->created_by_user_id)->toBe($this->scene['owner']->id)
        ->and($equipement->id)->not->toBe($idClient)
        ->and($equipement->reference)->toBe('EQP-0001');
});

it('valide la création en liste blanche : champs requis, énumérations, dates, bien et lot', function (): void {
    $url = C::url($this->scene['org'], '/equipment');
    $base = ['property_id' => $this->scene['unit']->property_id, 'name' => 'Pompe'];
    $cle = fn (): array => ['Idempotency-Key' => 'valid-'.bin2hex(random_bytes(5))];
    C::comme($this, $this->scene['owner']);

    $this->postJson($url, [], $cle())->assertUnprocessable()->assertJsonPath('code', 'validation_failed');
    $this->postJson($url, ['name' => 'Pompe'], $cle())->assertUnprocessable();
    $this->postJson($url, ['property_id' => 'x', 'name' => 'Pompe'], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'name' => 'P'], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'name' => str_repeat('a', 121)], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'brand' => str_repeat('a', 121)], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'category' => 'magie'], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'notes' => str_repeat('a', 1001)], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'installed_on' => '2025-02-30'], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'installed_on' => '2025-06-01', 'warranty_ends_on' => '2025-05-31'], $cle())->assertUnprocessable();
    $this->postJson($url, [...$base, 'warranty_ends_on' => '2020-05-31'], $cle())->assertCreated()->assertJsonPath('data.category', 'other');
    $this->postJson($url, [...$base, 'installed_on' => '2025-06-01', 'warranty_ends_on' => '2025-06-01'], $cle())->assertCreated();
    expect(Equipment::query()->withoutGlobalScopes()->count())->toBe(2);
});

it('refuse un bien ou un lot d\'une autre organisation, et un lot étranger au bien', function (): void {
    $autre = C::agence();
    $autreLot = L::lot($this->scene['org']);
    $url = C::url($this->scene['org'], '/equipment');
    C::comme($this, $this->scene['owner']);
    $cle = fn (): array => ['Idempotency-Key' => 'place-'.bin2hex(random_bytes(5))];

    $this->postJson($url, ['property_id' => $autre['unit']->property_id, 'name' => 'Pompe'], $cle())->assertNotFound()->assertJsonPath('code', 'property_not_found');
    $this->postJson($url, ['property_id' => (string) Str::uuid(), 'name' => 'Pompe'], $cle())->assertNotFound();
    $this->postJson($url, ['property_id' => $this->scene['unit']->property_id, 'unit_id' => $autre['unit']->id, 'name' => 'Pompe'], $cle())->assertNotFound();
    $this->postJson($url, ['property_id' => $this->scene['unit']->property_id, 'unit_id' => $autreLot->id, 'name' => 'Pompe'], $cle())
        ->assertUnprocessable()->assertJsonPath('code', 'equipment_placement_invalid');
    expect(Equipment::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('l\'aperçu compte équipements, plans et interventions, et moyenne les délais sur 90 jours', function (): void {
    $scene = $this->scene;
    $a = (string) E::creer($this, $scene)->assertCreated()->json('data.id');
    $b = (string) E::creer($this, $scene, ['name' => 'Ascenseur', 'category' => 'elevator'])->assertCreated()->json('data.id');
    E::creer($this, $scene, ['name' => 'Robinet', 'category' => 'plumbing'])->assertCreated();
    $d = (string) E::creer($this, $scene, ['name' => 'Alarme', 'category' => 'fire_safety'])->assertCreated()->json('data.id');
    foreach ([[$a, ['needs_maintenance']], [$b, ['needs_maintenance', 'under_repair']], [$d, ['needs_maintenance', 'under_repair', 'out_of_service']]] as [$id, $etapes]) {
        foreach ($etapes as $etat) {
            $this->postJson(C::url($scene['org'], "/equipment/{$id}/status"), ['status' => $etat])->assertOk();
        }
    }

    $actif = (string) E::plan($this, $scene, $a, ['first_due_on' => '2026-11-18'])->assertCreated()->json('data.id');
    $inactif = (string) E::plan($this, $scene, $b)->assertCreated()->json('data.id');
    $this->postJson(C::url($scene['org'], "/maintenance-plans/{$inactif}/deactivate"))->assertOk();
    E::plan($this, $scene, $d)->assertCreated();
    $supprime = (string) E::plan($this, $scene, $d)->assertCreated()->json('data.id');
    $this->deleteJson(C::url($scene['org'], "/maintenance-plans/{$supprime}"))->assertNoContent();

    $creer = function (string $jour, string $titre) use ($scene): string {
        $this->travelTo(CarbonImmutable::parse($jour.' 10:00:00'));
        C::comme($this, $scene['owner']);

        return (string) $this->postJson(C::url($scene['org'], '/interventions'), ['unit_id' => $scene['unit']->id, 'nature_term_id' => C::nature(), 'title' => $titre, 'description' => 'Contrôle périodique'],
            ['Idempotency-Key' => 'apercu-'.bin2hex(random_bytes(5))])->assertCreated()->json('data.id');
    };
    $terminer = fn (string $id, string $jour, string $statut = 'completed') => Intervention::query()->withoutGlobalScopes()->whereKey($id)->update(['status' => $statut, 'completed_on' => $jour]);

    $ancienne = $creer('2026-06-01', 'Ancienne');
    $terminer($ancienne, '2026-06-05');
    $trois = $creer('2026-11-01', 'Trois jours');
    $terminer($trois, '2026-11-04');
    $quatre = $creer('2026-11-05', 'Quatre jours');
    $terminer($quatre, '2026-11-09', 'closed');
    $creer('2026-10-31', 'Mois précédent');
    $this->travelTo(CarbonImmutable::parse(C::AUJOURDHUI));
    C::comme($this, $scene['owner']);

    $this->getJson(C::url($scene['org'], '/maintenance/overview'))->assertOk()->assertExactJson(['data' => [
        'equipment' => ['total' => 4, 'operational' => 1, 'needs_maintenance' => 1, 'under_repair' => 1, 'out_of_service' => 1],
        'plans' => ['active' => 2, 'inactive' => 1, 'overdue' => 0],
        'interventions' => ['this_month' => 2, 'average_days' => 3.5],
    ]]);

    $this->travelTo(CarbonImmutable::parse('2026-11-19 10:00:00'));
    C::comme($this, $scene['owner']);
    $this->getJson(C::url($scene['org'], '/maintenance/overview'))->assertOk()->assertJsonPath('data.plans.overdue', 1)->assertJsonPath('data.interventions.this_month', 2);
    expect($actif)->not->toBe('');

    $this->travelTo(CarbonImmutable::parse('2027-02-20 10:00:00'));
    C::comme($this, $scene['owner']);
    $this->getJson(C::url($scene['org'], '/maintenance/overview'))->assertOk()->assertJsonPath('data.interventions.this_month', 0)->assertJsonPath('data.interventions.average_days', null);
});
