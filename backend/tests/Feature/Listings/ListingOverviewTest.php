<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Str;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo('2026-11-16 10:00:00');
    M::semer();
    $this->org = C::organisation();

    $this->publiee = M::annonce($this->org, ['title' => 'Studio des Canuts', 'price_minor' => 7000]);
    $this->travelTo('2026-11-16 11:00:00');
    $this->brouillon = M::annonce($this->org, ['title' => 'Maison à Vaise', 'price_minor' => 12000, 'city_id' => null], ListingStatus::Draft);
    $this->travelTo('2026-11-16 12:00:00');
    $this->archivee = M::annonce($this->org, ['title' => 'Ancien local', 'price_minor' => 9000], ListingStatus::Archived);

    $demande = fn (Listing $annonce, string $statut, string $le) => C::dans($this->org, fn () => ListingLead::query()->forceCreate([
        'listing_id' => $annonce->id, 'user_id' => (string) Str::uuid7(), 'requested_slot' => 'samedi', 'message' => 'Bonjour', 'status' => $statut, 'created_at' => $le,
    ]));
    $demande($this->publiee, 'new', '2026-11-10 10:00:00');
    $demande($this->publiee, 'answered', '2026-11-12 10:00:00');
    $demande($this->publiee, 'new', '2026-10-31 10:00:00');

    $this->url = M::url($this->org, '/overview');
    $this->actingAs(C::titulaire($this->org));
});

function titres(array $reponse): array
{
    return array_column($reponse['data'], 'title');
}

it('liste les annonces avec leurs demandes, les compteurs d\'onglets et les indicateurs', function (): void {
    $reponse = $this->getJson($this->url)->assertOk()->json();

    expect(titres($reponse))->toBe(['Ancien local', 'Maison à Vaise', 'Studio des Canuts'])
        ->and($reponse['counts'])->toBe(['all' => 3, 'draft' => 1, 'published' => 1, 'archived' => 1])
        ->and($reponse['kpis'])->toBe(['published' => 1, 'drafts' => 1, 'leads_this_month' => 2, 'leads_new' => 2])
        ->and($reponse['meta'])->toMatchArray(['page' => 1, 'per_page' => 25, 'total' => 3, 'last_page' => 1])
        ->and($reponse['data'][2]['leads'])->toBe(['total' => 3, 'new' => 2])
        ->and($reponse['data'][0]['leads'])->toBe(['total' => 0, 'new' => 0])
        ->and($reponse['data'][2]['price'])->toBe(['amount' => 7000, 'currency' => 'EUR'])
        ->and($reponse['facets']['cities'])->toBe([['id' => M::ville()->id, 'label' => M::ville()->name]])
        ->and((string) json_encode($reponse))->not->toContain('Bonjour');
});

it('filtre, cherche, trie et pagine', function (): void {
    $lire = fn (string $requete): array => $this->getJson($this->url.$requete)->assertOk()->json();

    expect(titres($lire('?view=published')))->toBe(['Studio des Canuts'])
        ->and(titres($lire('?q=canuts')))->toBe(['Studio des Canuts'])
        ->and(titres($lire('?q='.urlencode(M::ville()->name))))->toBe(['Ancien local', 'Studio des Canuts'])
        ->and(titres($lire('?q=%25')))->toBe([])
        ->and(titres($lire('?price_min=8000&price_max=10000')))->toBe(['Ancien local'])
        ->and(titres($lire('?city_id='.M::ville()->id)))->toBe(['Ancien local', 'Studio des Canuts'])
        ->and(titres($lire('?kind=long_term')))->toBe([])
        ->and(titres($lire('?sort=price_minor')))->toBe(['Studio des Canuts', 'Ancien local', 'Maison à Vaise'])
        ->and(titres($lire('?per_page=2&page=2')))->toBe(['Studio des Canuts']);
});

it('exige un jeton, un rôle de gestion, la bonne organisation et des paramètres en liste blanche', function (): void {
    foreach (['?view=louee', '?kind=x', '?sort=views', '?city_id=1', '?price_min=-1', '?per_page=101'] as $requete) {
        $this->getJson($this->url.$requete)->assertUnprocessable();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson($this->url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    $autre = C::organisation();
    C::changerDeCompte($this, C::titulaire($autre));
    $this->getJson($this->url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    expect($this->getJson(M::url($autre, '/overview'))->assertOk()->json('data'))->toBe([]);

    auth()->forgetGuards();
    $this->getJson($this->url)->assertUnauthorized();
});
