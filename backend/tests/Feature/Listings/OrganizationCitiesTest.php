<?php

declare(strict_types=1);

use App\Modules\Geography\Models\City;
use App\Modules\Organizations\Enums\MemberRole;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
    $this->actingAs(C::titulaire($this->org));
});

it('exige un jeton et le rôle owner, admin ou manager, dans l\'organisation', function (): void {
    $url = M::url($this->org, '/cities?q=Lyo');

    auth()->forgetGuards();
    $this->getJson($url)->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson($url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Manager));
    $this->getJson($url)->assertOk();
});

it('cherche une commune avec son identifiant, à partir de 2 caractères', function (): void {
    $lyon = M::ville('lyon');

    $reponse = $this->getJson(M::url($this->org, '/cities?q=Ly'))->assertOk();

    expect($reponse->json('data'))->toBe([['id' => $lyon->id, 'name' => 'Lyon', 'postal_code' => '69001', 'country' => 'FR']]);
    $this->getJson(M::url($this->org, '/cities?q=690'))->assertOk()->assertJsonPath('data.0.name', 'Lyon');
});

it('refuse une recherche absente ou trop courte', function (): void {
    foreach (['', '?q=', '?q=L', '?q=%20L%20', '?q='.str_repeat('a', 81)] as $requete) {
        $this->getJson(M::url($this->org, "/cities{$requete}"))->assertUnprocessable()->assertJsonPath('code', 'validation_failed')->assertJsonValidationErrors(['q']);
    }
});

it('plafonne à 20 résultats et neutralise les jokers de LIKE', function (): void {
    foreach (range(1, 25) as $n) {
        City::factory()->create(['name' => 'Tourville '.$n, 'slug' => 'tourville-'.$n]);
    }

    expect($this->getJson(M::url($this->org, '/cities?q=Tourville'))->assertOk()->json('data'))->toHaveCount(20);
    $this->getJson(M::url($this->org, '/cities?q='.urlencode('%%')))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(M::url($this->org, '/cities?q='.urlencode('L_on')))->assertOk()->assertJsonCount(0, 'data');
});

it('donne le city_id qui permet de renseigner une annonce', function (): void {
    $ville = $this->getJson(M::url($this->org, '/cities?q=Lyon'))->assertOk()->json('data.0');
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce(['city_id' => $ville['id']]))->assertCreated();

    expect($annonce->json('data.city_id'))->toBe($ville['id'])->and($annonce->json('data.city.name'))->toBe('Lyon');
});
