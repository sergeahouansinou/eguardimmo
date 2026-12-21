<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Support\SearchText;
use App\Shared\Audit\AuditLog;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
    $this->recherche = fn (string $requete): array => $this->getJson('/api/v1/marketplace/listings?'.$requete)->assertOk()->json('data.*.title');
    $this->compter = fn (string $requete = ''): int => $this->getJson('/api/v1/marketplace/listings/count?'.$requete)->assertOk()->json('data.count');
});

function annoncesTitrees(array $titres): void
{
    foreach ($titres as $titre) {
        M::annonce(test()->org, ['title' => $titre]);
    }
}

it('cherche par titre, sans compte', function (): void {
    annoncesTitrees(['Loft des Pentes', 'Studio calme', 'Maison du port']);

    expect(($this->recherche)('q=loft'))->toBe(['Loft des Pentes'])
        ->and(($this->recherche)('q=des%20pentes'))->toBe(['Loft des Pentes'])
        ->and(($this->recherche)('q=inconnu'))->toBe([])
        ->and(($this->recherche)(''))->toHaveCount(3);
});

it('ignore la casse et les accents, dans les deux sens', function (): void {
    annoncesTitrees(['Café de la Gare Crème', 'Villa Électrique', 'Chalet des Alpes']);

    expect(($this->recherche)('q=cafe'))->toBe(['Café de la Gare Crème'])
        ->and(($this->recherche)('q='.rawurlencode('CAFÉ')))->toBe(['Café de la Gare Crème'])
        ->and(($this->recherche)('q='.rawurlencode('gare crème')))->toBe(['Café de la Gare Crème'])
        ->and(($this->recherche)('q=electrique'))->toBe(['Villa Électrique'])
        ->and(($this->recherche)('q='.rawurlencode('ÉLECTRIQUE')))->toBe(['Villa Électrique'])
        ->and(($this->recherche)('q='.rawurlencode('  alpes  ')))->toBe(['Chalet des Alpes']);
});

it('traite %, _, ! et \\ comme des caractères littéraux', function (): void {
    annoncesTitrees(['Remise 100% soleil', 'Remise 100 soleil', 'Loft_A', 'LoftXA', 'Wow! vue', 'Wow vue']);

    expect(($this->recherche)('q='.rawurlencode('0%')))->toBe(['Remise 100% soleil'])
        ->and(($this->recherche)('q='.rawurlencode('% sol')))->toBe(['Remise 100% soleil'])
        ->and(($this->recherche)('q='.rawurlencode('loft_a')))->toBe(['Loft_A'])
        ->and(($this->recherche)('q='.rawurlencode('w! ')))->toBe(['Wow! vue'])
        ->and(($this->recherche)('q='.rawurlencode('a\\b')))->toBe([])
        ->and(($this->recherche)('q='.rawurlencode("x' OR '1'='1")))->toBe([])
        ->and(($this->recherche)('q='.rawurlencode('__')))->toBe([]);
});

it('refuse un terme trop court, trop long, avec balises ou qui n\'est pas une chaîne', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/listings?{$requete}")->assertUnprocessable()->assertJsonValidationErrors('q');
    $this->getJson("/api/v1/marketplace/listings/count?{$requete}")->assertUnprocessable()->assertJsonValidationErrors('q');
})->with([
    'un caractère' => ['q=a'],
    'un caractère entouré d\'espaces' => ['q=%20a%20'],
    '81 caractères' => ['q='.str_repeat('a', 81)],
    'balise' => ['q=%3Cb%3Elo'],
    'tableau' => ['q[]=loft'],
]);

it('accepte 80 caractères et traite un terme vide comme une absence de filtre', function (): void {
    annoncesTitrees(['Loft des Pentes', 'Studio calme']);

    expect(($this->recherche)('q='.str_repeat('a', 80)))->toBe([])
        ->and(($this->recherche)('q='))->toHaveCount(2)
        ->and(($this->recherche)('q=%20%20'))->toHaveCount(2);
});

it('se combine avec les autres filtres, le tri et les curseurs', function (): void {
    foreach ([['Loft Alpha', 9000], ['Loft Beta', 7000], ['Loft Gamma', 8000]] as [$titre, $prix]) {
        M::annonce($this->org, ['title' => $titre, 'price_minor' => $prix, 'category' => 'studio']);
    }
    M::annonce($this->org, ['title' => 'Maison Delta', 'price_minor' => 7500, 'category' => 'studio']);
    M::annonce($this->org, ['title' => 'Loft Epsilon', 'price_minor' => 7600, 'category' => 'house']);

    expect(($this->recherche)('q=loft&category=studio&sort=price_asc'))->toBe(['Loft Beta', 'Loft Gamma', 'Loft Alpha'])
        ->and(($this->recherche)('q=loft&min_price=7500&max_price=8500&sort=price_desc'))->toBe(['Loft Gamma', 'Loft Epsilon']);

    $p1 = $this->getJson('/api/v1/marketplace/listings?q=loft&category=studio&sort=price_asc&per_page=2')->assertOk();
    $p2 = $this->getJson('/api/v1/marketplace/listings?q=loft&category=studio&sort=price_asc&per_page=2&after='.$p1->json('meta.next_cursor'))->assertOk();

    expect($p1->json('data.*.title'))->toBe(['Loft Beta', 'Loft Gamma'])
        ->and($p1->json('meta.has_more'))->toBeTrue()
        ->and($p2->json('data.*.title'))->toBe(['Loft Alpha'])
        ->and($p2->json('meta.has_more'))->toBeFalse();

    $this->getJson('/api/v1/marketplace/listings?q=loft&sort=price_asc&after=zzz')->assertUnprocessable();
    $this->getJson('/api/v1/marketplace/listings?q=loft&sort=recent&after='.$p1->json('meta.next_cursor'))->assertUnprocessable();
});

it('retrouve une annonce après création ou modification de son titre par l\'agence', function (): void {
    $this->actingAs(C::titulaire($this->org));
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce(['title' => 'Zénith Océan']))->assertCreated()->json('data');
    $this->postJson(M::url($this->org, "/{$annonce['id']}/publish"), ['lock_version' => 1])->assertOk();
    auth()->forgetGuards();

    expect(($this->recherche)('q=zenith%20ocean'))->toBe(['Zénith Océan']);

    C::changerDeCompte($this, C::titulaire($this->org));
    $this->patchJson(M::url($this->org, "/{$annonce['id']}"), ['lock_version' => 2, 'title' => 'Étoile du Nord'])->assertOk();
    auth()->forgetGuards();

    expect(($this->recherche)('q=zenith'))->toBe([])
        ->and(($this->recherche)('q=etoile'))->toBe(['Étoile du Nord']);
});

it('compte comme la recherche, avec les mêmes filtres, sans compte', function (): void {
    foreach ([['Loft Alpha', 9000], ['Loft Beta', 7000], ['Studio Gamma', 8000]] as [$titre, $prix]) {
        M::annonce($this->org, ['title' => $titre, 'price_minor' => $prix]);
    }
    M::annonce($this->org, ['title' => 'Loft Brouillon'], ListingStatus::Draft);
    M::annonce($this->org, ['title' => 'Loft Archivé'], ListingStatus::Archived);

    $this->getJson('/api/v1/marketplace/listings/count')->assertOk()->assertExactJson(['data' => ['count' => 3]]);

    foreach (['q=loft', 'q=LOFT&min_price=8000', 'min_price=7500&max_price=8500', 'q=zzz', 'place=lyon', 'place=inconnue', 'kind=short_stay', 'kind=long_term', 'guests=5', 'guests=2&q=studio'] as $requete) {
        expect(($this->compter)($requete))->toBe(count(($this->recherche)("{$requete}&per_page=24")), $requete);
    }
    expect(($this->compter)('q=loft'))->toBe(2)->and(($this->compter)('place=inconnue'))->toBe(0);
});

it('compte toutes les annonces correspondantes, sans tenir compte de la pagination ni du tri', function (): void {
    annoncesTitrees(['Loft A1', 'Loft A2', 'Loft A3', 'Loft A4', 'Loft A5']);

    expect(($this->compter)('q=loft&per_page=2&sort=price_desc&after=zzz'))->toBe(5);
});

it('valide les filtres du compteur comme ceux de la recherche', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/listings/count?{$requete}")->assertUnprocessable();
})->with(['kind=boat', 'category=castle', 'guests=0', 'guests=51', 'min_price=-1', 'min_price=5000&max_price=100', 'place=Lyon%20!', 'amenities[]=jacuzzi', 'amenities=wifi']);

it('limite le compteur comme la recherche : 60 requêtes par minute et par IP', function (): void {
    foreach (range(1, 60) as $_) {
        $this->getJson('/api/v1/marketplace/listings/count')->assertOk();
    }

    $this->getJson('/api/v1/marketplace/listings/count')->assertTooManyRequests()->assertHeader('Retry-After');
});

it('ne capture pas le compteur par la fiche d\'annonce', function (): void {
    annoncesTitrees(['Loft']);

    $this->getJson('/api/v1/marketplace/listings/count')->assertOk()->assertJsonStructure(['data' => ['count']])->assertJsonMissingPath('data.ref');
    $this->getJson('/api/v1/marketplace/listings/aaaaaaaaaaaa')->assertNotFound()->assertJsonPath('code', 'listing_not_found');
});

it('n\'écrit pas la forme de recherche dans le journal d\'activité', function (): void {
    $this->actingAs(C::titulaire($this->org));
    $annonce = $this->postJson(M::url($this->org), M::corpsAnnonce(['title' => 'Journal']))->assertCreated()->json('data');
    $this->patchJson(M::url($this->org, "/{$annonce['id']}"), ['lock_version' => 1, 'title' => 'Journal bis'])->assertOk();

    $traces = AuditLog::query()->where('subject_type', 'listing')->get();
    expect(json_encode($traces->pluck('changes')))->not->toContain('title_search')
        ->and(Listing::query()->findOrFail($annonce['id'])->title_search)->toBe('journal bis');
});

it('répond 422 et jamais 500 quand un paramètre tableau remplace une chaîne, sur la recherche et le compteur', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/listings?{$requete}")->assertUnprocessable();
    $this->getJson("/api/v1/marketplace/listings/count?{$requete}")->assertStatus(in_array(explode('[', $requete)[0], ['sort', 'after', 'per_page', 'cursor'], true) ? 200 : 422);
})->with(['sort[]=x', 'sort[a]=x', 'kind[]=short_stay', 'category[]=studio', 'place[]=lyon', 'q[]=loft', 'per_page[]=2', 'after[]=x', 'min_price[]=1', 'guests[]=2']);

it('répond 422 sur les avis quand un paramètre tableau remplace une chaîne', function (string $requete): void {
    $annonce = M::annonce($this->org);

    $this->getJson("/api/v1/marketplace/listings/{$annonce->public_ref}/reviews?{$requete}")->assertUnprocessable();
})->with(['sort[]=x', 'sort[a]=top', 'rating[]=5', 'per_page[]=2', 'cursor[]=x', 'cursor[a]=b']);

it('ne dépasse jamais la colonne title_search, même pour un titre à translittération longue', function (): void {
    $titre = str_repeat('ﬃ', 120);
    $annonce = M::annonce($this->org, ['title' => $titre]);

    $stocke = (string) C::dans($this->org, fn (): Listing => Listing::query()->findOrFail($annonce->id))->title_search;

    expect(mb_strlen($stocke))->toBe(255)->and($stocke)->toBe(substr(str_repeat('ffi', 120), 0, 255))
        ->and(mb_strlen(SearchText::forColumn(str_repeat('ß', 300))))->toBe(255)
        ->and(SearchText::forColumn('Étoile  du Nord '))->toBe('etoile du nord')
        ->and(($this->recherche)('q=ffiffiffi'))->toBe([$titre]);
});

it('ne tronque pas le terme cherché, seulement la valeur stockée', function (): void {
    $titre = str_repeat('œ', 100).' fin';
    annoncesTitrees([$titre]);

    expect(($this->recherche)('q=oeoe'))->toBe([$titre])
        ->and(($this->recherche)('q='.rawurlencode(str_repeat('œ', 40))))->toBe([$titre]);
});

it('renvoie zéro annonce, et non toutes, pour un terme sans aucun caractère comparable', function (string $terme): void {
    annoncesTitrees(['Loft des Pentes', 'Studio calme', '中文 appartement']);
    $requete = 'q='.rawurlencode($terme);

    expect(($this->recherche)($requete))->toBe([])
        ->and(($this->compter)($requete))->toBe(0)
        ->and(($this->recherche)("{$requete}&sort=price_asc&category=apartment"))->toBe([])
        ->and(($this->compter)("{$requete}&place=lyon"))->toBe(0);
    expect(($this->compter)(''))->toBe(3);
})->with(['idéogrammes' => '中文', 'émojis' => '😀😀', 'émoji et espace' => '😀 😀', 'lettre sans équivalent' => 'ǅǅ']);

it('garde le terme utile quand il est mêlé à des caractères non comparables', function (): void {
    annoncesTitrees(['Loft des Pentes', 'Studio calme']);

    expect(($this->recherche)('q='.rawurlencode('😀loft')))->toBe(['Loft des Pentes'])
        ->and(($this->compter)('q='.rawurlencode('loft 😀')))->toBe(1);
});
