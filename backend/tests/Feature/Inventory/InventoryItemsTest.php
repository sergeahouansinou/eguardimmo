<?php

declare(strict_types=1);

use App\Modules\Inventory\Models\InventoryMovement;
use App\Shared\Audit\AuditLog;
use Tests\Feature\Inventory\InventoryContext as S;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->actingAs($this->titulaire);
});

it('crée un article avec son stock initial, sa référence continue et sa devise', function (): void {
    $site = C::site($this->org);
    $lot = C::lot($this->org, $site);
    $fournisseur = C::partie($this->org);

    $reponse = $this->postJson(S::url($this->org, '/items'), S::article([
        'quantity' => 12, 'min_quantity' => 3, 'max_quantity' => 40, 'unit_cost_minor' => 450,
        'supplier_id' => $fournisseur->id, 'unit_id' => $lot->id, 'location' => 'Local technique', 'barcode' => '3760001234567', 'notes' => 'Parfum citron',
    ]))->assertCreated();

    $reponse->assertJsonPath('data.reference', 'ART-0001')
        ->assertJsonPath('data.name', 'Savon liquide')
        ->assertJsonPath('data.category', 'cleaning')
        ->assertJsonPath('data.unit', 'bidon')
        ->assertJsonPath('data.quantity', 12)
        ->assertJsonPath('data.min_quantity', 3)
        ->assertJsonPath('data.max_quantity', 40)
        ->assertJsonPath('data.unit_cost_minor', 450)
        ->assertJsonPath('data.currency', 'EUR')
        ->assertJsonPath('data.value_minor', 5400)
        ->assertJsonPath('data.supplier.id', $fournisseur->id)
        ->assertJsonPath('data.property.id', $site->id)
        ->assertJsonPath('data.property.name', $site->name)
        ->assertJsonPath('data.unit_ref.id', $lot->id)
        ->assertJsonPath('data.unit_ref.name', $lot->reference)
        ->assertJsonPath('data.active', true)
        ->assertJsonPath('data.low', false);
    expect($reponse->json('data.last_restock_at'))->not->toBeNull()->and($reponse->json('data.created_at'))->not->toBeNull();

    $mouvements = $this->getJson(S::url($this->org, '/items/'.$reponse->json('data.id').'/movements'))->assertOk()->json('data');
    expect($mouvements)->toHaveCount(1)
        ->and($mouvements[0]['kind'])->toBe('in')
        ->and($mouvements[0]['quantity'])->toBe(12)
        ->and($mouvements[0]['quantity_before'])->toBe(0)
        ->and($mouvements[0]['quantity_after'])->toBe(12)
        ->and($mouvements[0]['reason'])->toBe('Stock initial')
        ->and($mouvements[0]['actor']['id'])->toBe($this->titulaire->id)
        ->and($mouvements[0]['item']['unit'])->toBe('bidon');
});

it('numérote les références sans trou par organisation', function (): void {
    foreach (['ART-0001', 'ART-0002', 'ART-0003'] as $reference) {
        $this->postJson(S::url($this->org, '/items'), S::article())->assertCreated()->assertJsonPath('data.reference', $reference)->assertJsonPath('data.quantity', 0);
    }
    expect(InventoryMovement::query()->count())->toBe(0);

    $autre = C::organisation();
    C::changerDeCompte($this, C::titulaire($autre));
    $this->postJson(S::url($autre, '/items'), S::article())->assertCreated()->assertJsonPath('data.reference', 'ART-0001');

    C::changerDeCompte($this, $this->titulaire);
    $this->postJson(S::url($this->org, '/items'), S::article())->assertCreated()->assertJsonPath('data.reference', 'ART-0004');
});

it('ne consomme pas de numéro quand la création est refusée', function (): void {
    $this->postJson(S::url($this->org, '/items'), S::article(['supplier_id' => '0199f5d2-0000-7000-8000-000000000001']))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    $this->postJson(S::url($this->org, '/items'), S::article())->assertCreated()->assertJsonPath('data.reference', 'ART-0001');
});

it('valide l\'entrée en liste blanche et ignore l\'organisation fournie par le client', function (): void {
    $autre = C::organisation();
    $url = S::url($this->org, '/items');

    $this->postJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['name', 'category', 'unit']);
    $this->postJson($url, S::article(['category' => 'jardin']))->assertUnprocessable()->assertJsonValidationErrors(['category']);
    $this->postJson($url, S::article(['name' => str_repeat('a', 121)]))->assertUnprocessable()->assertJsonValidationErrors(['name']);
    $this->postJson($url, S::article(['quantity' => -1]))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, S::article(['quantity' => 1.5]))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, S::article(['unit_cost_minor' => 12.5]))->assertUnprocessable()->assertJsonValidationErrors(['unit_cost_minor']);
    $this->postJson($url, S::article(['min_quantity' => 5, 'max_quantity' => 2]))->assertUnprocessable()->assertJsonValidationErrors(['max_quantity']);
    $this->postJson($url, S::article(['max_quantity' => 0, 'min_quantity' => 0]))->assertCreated();

    $cree = $this->postJson($url, S::article(['organization_id' => $autre->id, 'active' => false, 'reference' => 'ART-9999', 'quantity' => 4, 'currency' => 'USD']))->assertCreated();
    $cree->assertJsonPath('data.active', true)->assertJsonPath('data.currency', 'EUR')->assertJsonPath('data.quantity', 4);
    expect($cree->json('data.reference'))->not->toBe('ART-9999')
        ->and(S::enBase($this->org, $cree->json('data.id'))->organization_id)->toBe($this->org->id);
});

it('refuse un fournisseur, un bien ou un lot d\'une autre organisation ou incohérent', function (): void {
    $autre = C::organisation();
    $url = S::url($this->org, '/items');
    $siteEtranger = C::site($autre);
    $lotEtranger = C::lot($autre, $siteEtranger);
    $site = C::site($this->org);
    $autreSite = C::site($this->org);
    $lot = C::lot($this->org, $site);

    $this->postJson($url, S::article(['supplier_id' => C::partie($autre)->id]))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    $this->postJson($url, S::article(['property_id' => $siteEtranger->id]))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    $this->postJson($url, S::article(['unit_id' => $lotEtranger->id]))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    $this->postJson($url, S::article(['unit_id' => $lot->id, 'property_id' => $autreSite->id]))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    $this->postJson($url, S::article(['property_id' => $site->id]))->assertCreated()->assertJsonPath('data.property.id', $site->id)->assertJsonPath('data.unit_ref', null);
});

it('modifie un article sans toucher au stock et le désactive sans le supprimer', function (): void {
    $article = S::creerArticle($this->org, ['quantity' => 10, 'min_quantity' => 2]);
    $url = S::url($this->org, "/items/{$article->id}");
    $fournisseur = C::partie($this->org);

    $this->patchJson($url, ['name' => 'Savon doux', 'category' => 'toilet', 'min_quantity' => 4, 'max_quantity' => 30, 'unit_cost_minor' => 800, 'supplier_id' => $fournisseur->id, 'quantity' => 999, 'reference' => 'ART-0', 'organization_id' => C::organisation()->id])
        ->assertOk()
        ->assertJsonPath('data.name', 'Savon doux')
        ->assertJsonPath('data.category', 'toilet')
        ->assertJsonPath('data.min_quantity', 4)
        ->assertJsonPath('data.max_quantity', 30)
        ->assertJsonPath('data.unit_cost_minor', 800)
        ->assertJsonPath('data.value_minor', 8000)
        ->assertJsonPath('data.supplier.id', $fournisseur->id)
        ->assertJsonPath('data.quantity', 10)
        ->assertJsonPath('data.reference', $article->reference);

    $this->patchJson($url, ['supplier_id' => null, 'max_quantity' => null])->assertOk()->assertJsonPath('data.supplier', null)->assertJsonPath('data.max_quantity', null);
    $this->patchJson($url, ['min_quantity' => 50, 'max_quantity' => 20])->assertUnprocessable()->assertJsonValidationErrors(['max_quantity']);
    $this->patchJson($url, ['max_quantity' => 1])->assertUnprocessable()->assertJsonPath('code', 'inventory_range_invalid');
    $this->patchJson($url, ['name' => null])->assertUnprocessable()->assertJsonValidationErrors(['name']);
    $this->patchJson($url, ['active' => false])->assertOk()->assertJsonPath('data.active', false);

    expect(S::enBase($this->org, $article->id)->quantity)->toBe(10);
    $this->getJson($url)->assertOk()->assertJsonPath('data.active', false);
    expect(AuditLog::query()->where('subject_id', $article->id)->where('action', 'like', '%updated')->exists())->toBeTrue();
});

it('lie un article à un lot puis le détache', function (): void {
    $article = S::creerArticle($this->org);
    $site = C::site($this->org);
    $lot = C::lot($this->org, $site);
    $url = S::url($this->org, "/items/{$article->id}");

    $this->patchJson($url, ['unit_id' => $lot->id])->assertOk()->assertJsonPath('data.unit_ref.id', $lot->id)->assertJsonPath('data.property.id', $site->id);
    $this->patchJson($url, ['unit_id' => null, 'property_id' => null])->assertOk()->assertJsonPath('data.unit_ref', null)->assertJsonPath('data.property', null);
    $autre = C::organisation();
    $this->patchJson($url, ['unit_id' => C::lot($autre, C::site($autre))->id])->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
});

it('liste, recherche, filtre et pagine les articles', function (): void {
    S::creerArticle($this->org, ['name' => 'Savon liquide', 'reference' => 'ART-0001', 'category' => 'cleaning', 'quantity' => 1, 'min_quantity' => 5]);
    S::creerArticle($this->org, ['name' => 'Serviette blanche', 'reference' => 'ART-0002', 'category' => 'linen', 'quantity' => 20, 'min_quantity' => 5, 'barcode' => '111222']);
    S::creerArticle($this->org, ['name' => 'Marteau 100%', 'reference' => 'ART-0003', 'category' => 'tools', 'quantity' => 3, 'min_quantity' => 1, 'active' => false, 'location' => 'Cave']);
    $url = S::url($this->org, '/items');
    $noms = fn (string $requete): array => array_column($this->getJson($url.$requete)->assertOk()->json('data'), 'name');

    expect($noms(''))->toBe(['Marteau 100%', 'Savon liquide', 'Serviette blanche'])
        ->and($noms('?search=SAVON'))->toBe(['Savon liquide'])
        ->and($noms('?search=ART-0002'))->toBe(['Serviette blanche'])
        ->and($noms('?search=111222'))->toBe(['Serviette blanche'])
        ->and($noms('?search=cave'))->toBe(['Marteau 100%'])
        ->and($noms('?search=100%25'))->toBe(['Marteau 100%'])
        ->and($noms('?search=%25'))->toBe(['Marteau 100%'])
        ->and($noms('?category=linen'))->toBe(['Serviette blanche'])
        ->and($noms('?low=1'))->toBe(['Savon liquide'])
        ->and($noms('?active=1'))->toBe(['Savon liquide', 'Serviette blanche'])
        ->and($noms('?active=0'))->toBe(['Marteau 100%'])
        ->and($noms('?active=1&low=1&category=cleaning'))->toBe(['Savon liquide']);

    $page = $this->getJson($url.'?per_page=2&page=2')->assertOk();
    expect(array_column($page->json('data'), 'name'))->toBe(['Serviette blanche'])
        ->and($page->json('meta'))->toBe(['page' => 2, 'per_page' => 2, 'total' => 3, 'last_page' => 2]);

    $this->getJson($url.'?category=jardin')->assertUnprocessable()->assertJsonValidationErrors(['category']);
    $this->getJson($url.'?per_page=500')->assertUnprocessable()->assertJsonValidationErrors(['per_page']);
    $this->getJson($url.'?low=peut-etre')->assertUnprocessable()->assertJsonValidationErrors(['low']);
});

it('marque « low » un article sous son stock minimum, actif ou non', function (): void {
    $bas = S::creerArticle($this->org, ['quantity' => 1, 'min_quantity' => 5]);
    $egal = S::creerArticle($this->org, ['quantity' => 5, 'min_quantity' => 5]);

    $this->getJson(S::url($this->org, "/items/{$bas->id}"))->assertJsonPath('data.low', true);
    $this->getJson(S::url($this->org, "/items/{$egal->id}"))->assertJsonPath('data.low', false);
});

it('range les liens en minuscules et garde la liste lisible quand le client envoie des majuscules', function (): void {
    $site = C::site($this->org);
    $lot = C::lot($this->org, $site);
    $url = S::url($this->org, '/items');

    $article = $this->postJson($url, S::article(['unit_id' => strtoupper($lot->id), 'property_id' => strtoupper($site->id)]))->assertCreated()->json('data');

    expect($article['unit_ref']['id'])->toBe($lot->id)->and($article['property']['id'])->toBe($site->id);
    $this->getJson($url)->assertOk()->assertJsonPath('data.0.unit_ref.id', $lot->id);
});
