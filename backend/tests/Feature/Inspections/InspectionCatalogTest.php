<?php

declare(strict_types=1);

use App\Modules\Inspections\Models\InspectionCatalogEntry;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Inspections\InspectionsRecordingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantWriteContext as W;

beforeEach(function (): void {
    I::monde($this);
});

it('liste le catalogue de base des zones et des types, avec des identifiants stables', function (): void {
    $zones = I::envoyer($this, 'get', '/inspection-zones')->assertOk()->json('data');
    $types = I::envoyer($this, 'get', '/inspection-element-types')->assertOk()->json('data');

    expect($zones)->toHaveCount(11)->and($zones[0])->toBe(['id' => 'system:entree', 'name' => 'Entrée', 'floor' => 0, 'system' => true])
        ->and($zones[5])->toBe(['id' => 'system:cave', 'name' => 'Cave', 'floor' => -1, 'system' => true])
        ->and($zones[3])->toBe(['id' => 'system:chambre-1', 'name' => 'Chambre 1', 'floor' => 1, 'system' => true])
        ->and($types)->toHaveCount(12)->and($types[4])->toBe(['id' => 'system:porte-dentree', 'name' => 'Porte d\'entrée', 'system' => true])
        ->and(array_column($types, 'name'))->toContain('Compteur de gaz', 'Clés remises');
});

it('crée, renomme et supprime une zone personnalisée sans toucher aux éléments déjà saisis', function (): void {
    $cree = I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Mezzanine', 'floor' => 2])->assertCreated();
    $id = $cree->json('data.id');

    expect($cree->json('data'))->toBe(['id' => $id, 'name' => 'Mezzanine', 'floor' => 2, 'system' => false])
        ->and(Str::isUuid($id))->toBeTrue();

    $defaut = I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Buanderie'])->assertCreated()->json('data');
    expect($defaut['floor'])->toBe(0);

    $brouillon = (string) I::brouillon($this)->assertCreated()->json('data.id');
    I::element($this, $brouillon, ['zone' => 'Mezzanine'])->assertCreated();

    I::envoyer($this, 'patch', "/inspection-zones/{$id}", ['name' => 'Étage haut', 'floor' => 3])->assertOk()->assertExactJson(['data' => ['id' => $id, 'name' => 'Étage haut', 'floor' => 3, 'system' => false]]);
    I::envoyer($this, 'patch', "/inspection-zones/{$id}", ['floor' => -5])->assertOk()->assertJsonPath('data.name', 'Étage haut');

    $liste = I::envoyer($this, 'get', '/inspection-zones')->json('data');
    expect(array_column($liste, 'name'))->toContain('Étage haut', 'Buanderie')->and($liste)->toHaveCount(13);

    I::envoyer($this, 'delete', "/inspection-zones/{$id}")->assertNoContent();
    expect(DB::table('inspection_catalog_entries')->count())->toBe(1)
        ->and(DB::table('inspection_elements')->value('zone'))->toBe('Mezzanine')
        ->and(W::actions())->toContain('inspections.catalog.created', 'inspections.catalog.updated', 'inspections.catalog.deleted');
    I::envoyer($this, 'delete', "/inspection-zones/{$id}")->assertNotFound()->assertJsonPath('code', 'inspection_catalog_not_found');
});

it('gère aussi les types d\'élément, sans étage', function (): void {
    $id = I::envoyer($this, 'post', '/inspection-element-types', ['name' => 'Volets roulants'])->assertCreated()->assertExactJson(['data' => ['id' => DB::table('inspection_catalog_entries')->value('id'), 'name' => 'Volets roulants', 'system' => false]])->json('data.id');

    I::envoyer($this, 'post', '/inspection-element-types', ['name' => 'Autre', 'floor' => 1])->assertUnprocessable()->assertJsonValidationErrors('floor');
    I::envoyer($this, 'patch', "/inspection-element-types/{$id}", ['floor' => 1])->assertUnprocessable();
    I::envoyer($this, 'patch', "/inspection-element-types/{$id}", ['name' => 'Stores'])->assertOk()->assertJsonPath('data.name', 'Stores');
    expect(I::envoyer($this, 'get', '/inspection-zones')->json('data'))->toHaveCount(11);
    I::envoyer($this, 'delete', "/inspection-element-types/{$id}")->assertNoContent();
});

it('refuse un doublon sans tenir compte de la casse ni des accents, contre le catalogue de base aussi', function (): void {
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Mezzanine'])->assertCreated();

    foreach (['mezzanine', ' MEZZANINE ', 'Entree', 'entrée', 'CAVE'] as $nom) {
        I::envoyer($this, 'post', '/inspection-zones', ['name' => $nom])->assertUnprocessable()->assertJsonValidationErrors('name');
    }

    I::envoyer($this, 'post', '/inspection-element-types', ['name' => 'Mezzanine'])->assertCreated();
    I::envoyer($this, 'post', '/inspection-element-types', ['name' => 'murs'])->assertUnprocessable()->assertJsonValidationErrors('name');

    $autre = I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Loggia'])->assertCreated()->json('data.id');
    I::envoyer($this, 'patch', "/inspection-zones/{$autre}", ['name' => 'mezzanine'])->assertUnprocessable()->assertJsonValidationErrors('name');
    I::envoyer($this, 'patch', "/inspection-zones/{$autre}", ['name' => 'LOGGIA'])->assertOk()->assertJsonPath('data.name', 'LOGGIA');
});

it('valide le nom et l\'étage', function (): void {
    I::envoyer($this, 'post', '/inspection-zones', [])->assertUnprocessable()->assertJsonValidationErrors('name');
    I::envoyer($this, 'post', '/inspection-zones', ['name' => str_repeat('a', 81)])->assertUnprocessable()->assertJsonValidationErrors('name');
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Haut', 'floor' => 61])->assertUnprocessable()->assertJsonValidationErrors('floor');
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Bas', 'floor' => -6])->assertUnprocessable()->assertJsonValidationErrors('floor');
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Milieu', 'floor' => 1.5])->assertUnprocessable()->assertJsonValidationErrors('floor');
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Tour', 'floor' => 60])->assertCreated();
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Sous-sol', 'floor' => -5])->assertCreated();
});

it('rend le catalogue de base immuable', function (): void {
    I::envoyer($this, 'patch', '/inspection-zones/system:salon', ['name' => 'Séjour'])->assertConflict()->assertJsonPath('code', 'inspection_catalog_system');
    I::envoyer($this, 'delete', '/inspection-zones/system:salon')->assertConflict()->assertJsonPath('code', 'inspection_catalog_system');
    I::envoyer($this, 'delete', '/inspection-element-types/system:murs')->assertConflict()->assertJsonPath('code', 'inspection_catalog_system');
    I::envoyer($this, 'delete', '/inspection-zones/system:murs')->assertNotFound()->assertJsonPath('code', 'inspection_catalog_not_found');
    I::envoyer($this, 'patch', '/inspection-zones/system:inconnu', ['name' => 'X'])->assertNotFound();
});

it('limite à cent suggestions personnalisées par organisation', function (): void {
    L::dans($this->org, function (): void {
        foreach (range(1, 100) as $i) {
            InspectionCatalogEntry::query()->create(['kind' => 'zone', 'name' => "Zone {$i}", 'name_key' => "zone {$i}", 'floor' => 0]);
        }
    });

    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Une de trop'])->assertConflict()->assertJsonPath('code', 'inspection_catalog_limit');
    I::envoyer($this, 'post', '/inspection-element-types', ['name' => 'Une de trop'])->assertConflict()->assertJsonPath('code', 'inspection_catalog_limit');

    $premier = (string) DB::table('inspection_catalog_entries')->value('id');
    I::envoyer($this, 'delete', "/inspection-zones/{$premier}")->assertNoContent();
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Une de trop'])->assertCreated();
});

it('cloisonne le catalogue : 401, 403, et chaque organisation ne voit que ses entrées', function (): void {
    $id = I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Mezzanine'])->assertCreated()->json('data.id');
    $autre = T::organisation('Immo Loire');
    $etranger = L::titulaire($autre);

    expect(array_column(I::envoyer($this, 'get', '/inspection-zones', [], $etranger, $autre)->assertOk()->json('data'), 'name'))->not->toContain('Mezzanine');
    I::envoyer($this, 'patch', "/inspection-zones/{$id}", ['name' => 'Pirate'], $etranger, $autre)->assertNotFound()->assertJsonPath('code', 'inspection_catalog_not_found');
    I::envoyer($this, 'delete', "/inspection-zones/{$id}", [], $etranger, $autre)->assertNotFound();
    I::envoyer($this, 'post', '/inspection-zones', ['name' => 'Mezzanine'], $etranger, $autre)->assertCreated();

    foreach ([['get', '/inspection-zones'], ['post', '/inspection-zones'], ['patch', "/inspection-zones/{$id}"], ['delete', "/inspection-zones/{$id}"], ['get', '/inspection-element-types'], ['post', '/inspection-element-types']] as [$methode, $chemin]) {
        I::envoyer($this, $methode, $chemin, ['name' => 'X'], $this->w['accountant'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    auth()->forgetGuards();
    $this->getJson(I::url($this, '/inspection-zones'))->assertUnauthorized();
    $this->postJson(I::url($this, '/inspection-zones'), ['name' => 'X'])->assertUnauthorized();
    $this->patchJson(I::url($this, "/inspection-zones/{$id}"), ['name' => 'X'])->assertUnauthorized();
    $this->deleteJson(I::url($this, "/inspection-zones/{$id}"))->assertUnauthorized();
});
