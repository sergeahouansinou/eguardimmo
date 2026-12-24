<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingKind;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\PriceUnit;
use App\Modules\Listings\Support\ApproximateLocation;
use Tests\Feature\Listings\AgencyContext as A;
use Tests\Feature\Listings\MarketplaceContext as M;
use Tests\Feature\Properties\PropertiesContext as C;

const CARTE_LYON = 'south=45.70&west=4.75&north=45.82&east=4.92';

function distanceEnMetres(float $lat1, float $lng1, float $lat2, float $lng2): float
{
    $r = 6371000;
    $a = sin(deg2rad($lat2 - $lat1) / 2) ** 2 + cos(deg2rad($lat1)) * cos(deg2rad($lat2)) * sin(deg2rad($lng2 - $lng1) / 2) ** 2;

    return 2 * $r * asin(sqrt($a));
}

beforeEach(function (): void {
    M::semer();
    $this->org = C::organisation();
});

it('renvoie les épingles de la zone avec la forme exacte de la carte, la position approximative et le total', function (): void {
    $agence = A::agence('Agence du Port', annonces: 0);
    $annonce = M::annonce($agence, ['title' => 'Loft des Pentes', 'neighbourhood' => 'Croix-Rousse']);

    $reponse = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk();

    expect($reponse->json('meta'))->toBe(['total' => 1, 'truncated' => false])
        ->and($reponse->json('data'))->toHaveCount(1)
        ->and(array_keys($reponse->json('data.0')))->toBe(['ref', 'kind', 'category', 'title', 'city', 'neighbourhood', 'price', 'price_unit', 'capacity', 'rooms', 'area_m2', 'amenities', 'min_nights', 'location', 'host', 'published_at', 'favorites_count', 'favorited_at', 'cover_url'])
        ->and($reponse->json('data.0.ref'))->toBe($annonce->public_ref)
        ->and($reponse->json('data.0.host'))->toBe(['name' => 'Agence du Port', 'agency_ref' => A::profil($agence)->public_ref])
        ->and(array_keys($reponse->json('data.0.location')))->toBe(['lat', 'lng']);

    $corps = $reponse->getContent();
    foreach ([$annonce->id, $annonce->organization_id, 'organization', 'unit_id', 'lock_version', 'status'] as $interdit) {
        expect($corps)->not->toContain((string) $interdit);
    }
});

it('place chaque épingle à 600 m au plus du centre de la ville, de façon stable, sans coordonnée exacte', function (): void {
    foreach (range(1, 15) as $i) {
        M::annonce($this->org);
    }

    $premiere = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk()->json('data');
    $seconde = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk()->json('data');
    $recherche = $this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data');

    expect($premiere)->toHaveCount(15)->and(array_column($premiere, 'location'))->toBe(array_column($seconde, 'location'));

    $positions = [];
    foreach ($premiere as $carte) {
        expect(distanceEnMetres(45.7640, 4.8357, $carte['location']['lat'], $carte['location']['lng']))->toBeLessThanOrEqual(605.0);
        $positions[$carte['ref']] = $carte['location'];
    }

    foreach ($recherche as $carte) {
        expect($carte['location'])->toBe($positions[$carte['ref']]);
    }
    expect(count(array_unique(array_map(fn (array $p): string => $p['lat'].','.$p['lng'], $positions))))->toBeGreaterThan(10);
});

it('calcule une position qui dépend de la référence et de la clé d\'application, pas de la base', function (): void {
    $a = ApproximateLocation::of(45.764, 4.8357, 'abcdefghjkmn');
    $b = ApproximateLocation::of(45.764, 4.8357, 'abcdefghjkmp');

    expect(ApproximateLocation::of(45.764, 4.8357, 'abcdefghjkmn'))->toBe($a)->and($b)->not->toBe($a);

    config(['app.key' => 'base64:'.base64_encode(random_bytes(32))]);

    expect(ApproximateLocation::of(45.764, 4.8357, 'abcdefghjkmn'))->not->toBe($a);
});

it('ne garde que les épingles dont la position est dans le rectangle, même minuscule', function (): void {
    foreach (range(1, 20) as $i) {
        M::annonce($this->org);
    }
    $toutes = collect($this->getJson('/api/v1/marketplace/listings?per_page=24')->assertOk()->json('data'))->mapWithKeys(fn (array $c): array => [$c['ref'] => $c['location']]);

    $centre = $toutes->first();
    $zone = ['south' => $centre['lat'] - 0.001205, 'north' => $centre['lat'] + 0.001205, 'west' => $centre['lng'] - 0.001705, 'east' => $centre['lng'] + 0.001705];
    $attendues = $toutes->filter(fn (array $p): bool => $p['lat'] >= $zone['south'] && $p['lat'] <= $zone['north'] && $p['lng'] >= $zone['west'] && $p['lng'] <= $zone['east'])->keys()->sort()->values()->all();

    $reponse = $this->getJson('/api/v1/marketplace/listings/map?'.http_build_query($zone))->assertOk();

    expect($attendues)->not->toBe([])->and(count($attendues))->toBeLessThan(20)
        ->and(collect($reponse->json('data'))->pluck('ref')->sort()->values()->all())->toBe($attendues)
        ->and($reponse->json('meta.total'))->toBe(count($attendues));
});

it('exclut brouillons, annonces archivées et annonces d\'autres villes hors zone', function (): void {
    $publiee = M::annonce($this->org);
    M::annonce($this->org, [], ListingStatus::Draft);
    M::annonce($this->org, [], ListingStatus::Archived);
    M::annonce($this->org, ['city_id' => M::ville('marseille')->id]);

    $reponse = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk();

    expect($reponse->json('data.*.ref'))->toBe([$publiee->public_ref])->and($reponse->json('meta'))->toBe(['total' => 1, 'truncated' => false]);

    $marseille = $this->getJson('/api/v1/marketplace/listings/map?south=43.2&west=5.3&north=43.4&east=5.5')->assertOk();
    expect($marseille->json('data'))->toHaveCount(1)->and($marseille->json('data.0.city.slug'))->toBe('marseille');
});

it('ne rend jamais une annonce non publiée, même quand sa référence est connue', function (): void {
    $brouillon = M::annonce($this->org, ['title' => 'Secret'], ListingStatus::Draft);

    $reponse = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk();

    expect($reponse->json('data'))->toBe([])->and($reponse->getContent())->not->toContain($brouillon->public_ref)->not->toContain('Secret');
});

it('répond vide, avec un total nul, sur une zone sans annonce', function (): void {
    M::annonce($this->org);

    $this->getJson('/api/v1/marketplace/listings/map?south=10&west=10&north=11&east=11')->assertOk()->assertExactJson(['data' => [], 'meta' => ['total' => 0, 'truncated' => false]]);
});

it('plafonne à 60 épingles, annonce le total réel et la troncature', function (): void {
    foreach (range(1, 62) as $i) {
        M::annonce($this->org, ['published_at' => now()->subMinutes($i)]);
    }

    $reponse = $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk();

    expect($reponse->json('data'))->toHaveCount(60)->and($reponse->json('meta'))->toBe(['total' => 62, 'truncated' => true])
        ->and(collect($reponse->json('data'))->pluck('ref')->unique())->toHaveCount(60);
});

it('applique les mêmes filtres que la recherche', function (): void {
    $long = M::annonce($this->org, ['title' => 'Maison familiale', 'kind' => ListingKind::LongTerm, 'price_unit' => PriceUnit::Month, 'price_minor' => 120000, 'category' => 'house', 'capacity' => 6, 'amenities' => ['wifi', 'parking']]);
    M::annonce($this->org, ['title' => 'Studio court', 'category' => 'studio', 'capacity' => 2, 'price_minor' => 5000, 'amenities' => ['wifi']]);
    $refs = fn (string $filtres): array => $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON.$filtres)->assertOk()->json('data.*.ref');

    expect($refs('&kind=long_term'))->toBe([$long->public_ref])
        ->and($refs('&category=house'))->toBe([$long->public_ref])
        ->and($refs('&guests=5'))->toBe([$long->public_ref])
        ->and($refs('&min_price=100000'))->toBe([$long->public_ref])
        ->and($refs('&max_price=10000'))->not->toContain($long->public_ref)
        ->and($refs('&amenities[]=parking'))->toBe([$long->public_ref])
        ->and($refs('&q=familiale'))->toBe([$long->public_ref])
        ->and($refs('&place=lyon'))->toHaveCount(2)
        ->and($refs('&place=marseille'))->toBe([])
        ->and($refs('&place=inconnue'))->toBe([])
        ->and($this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON.'&kind=long_term')->json('meta.total'))->toBe(1);
});

it('refuse une zone ou un filtre invalide', function (string $requete, string $champ): void {
    $this->getJson("/api/v1/marketplace/listings/map?{$requete}")->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'sans paramètre' => ['', 'south'],
    'ouest absent' => ['south=45&north=46&east=5', 'west'],
    'non numérique' => ['south=abc&west=4&north=46&east=5', 'south'],
    'notation scientifique' => ['south=1e1&west=4&north=46&east=5', 'south'],
    'tableau' => ['south[]=45&west=4&north=46&east=5', 'south'],
    'latitude hors limites' => ['south=-91&west=4&north=46&east=5', 'south'],
    'latitude nord hors limites' => ['south=45&west=4&north=91&east=5', 'north'],
    'longitude hors limites' => ['south=45&west=-181&north=46&east=5', 'west'],
    'sud au nord' => ['south=46&west=4&north=45&east=5', 'south'],
    'sud égal au nord' => ['south=45&west=4&north=45&east=5', 'south'],
    'ouest à l\'est' => ['south=45&west=5&north=46&east=4', 'west'],
    'surface trop étendue en latitude' => ['south=35&west=4&north=46&east=5', 'north'],
    'surface trop étendue en longitude' => ['south=45&west=-10&north=46&east=10', 'north'],
    'filtre genre inconnu' => ['south=45&west=4&north=46&east=5&kind=villa', 'kind'],
    'terme avec balise' => ['south=45&west=4&north=46&east=5&q=%3Cb%3E', 'q'],
    'terme tableau' => ['south=45&west=4&north=46&east=5&q[]=abc', 'q'],
    'équipement inconnu' => ['south=45&west=4&north=46&east=5&amenities[]=jacuzzi', 'amenities.0'],
    'prix maximal sous le minimal' => ['south=45&west=4&north=46&east=5&min_price=10&max_price=5', 'max_price'],
]);

it('ne confond pas la route de carte avec une référence d\'annonce', function (): void {
    $this->getJson('/api/v1/marketplace/listings/map')->assertUnprocessable();
    $this->getJson('/api/v1/marketplace/listings/maps')->assertNotFound();
});

it('applique un limiteur nommé propre à la carte', function (): void {
    for ($i = 1; $i <= 30; $i++) {
        expect($this->getJson('/api/v1/marketplace/listings/map?south=10&west=10&north=11&east=11')->status())->toBe(200);
    }

    $this->getJson('/api/v1/marketplace/listings/map?south=10&west=10&north=11&east=11')->assertTooManyRequests();
    $this->getJson('/api/v1/marketplace/listings/count')->assertOk();
});

it('rend location null quand la ville de l\'annonce n\'a pas de coordonnées exploitables', function (): void {
    $sansVille = M::annonce($this->org, ['city_id' => null]);

    $carte = collect($this->getJson('/api/v1/marketplace/listings')->assertOk()->json('data'))->firstWhere('ref', $sansVille->public_ref);

    expect($carte['location'])->toBeNull()->and($carte['city'])->toBeNull();
    $this->getJson('/api/v1/marketplace/listings/map?'.CARTE_LYON)->assertOk()->assertJsonPath('data', []);
});

it('enrichit les lieux de latitude, longitude et région', function (): void {
    $this->getJson('/api/v1/marketplace/places?q=lyo')->assertOk()->assertExactJson(['data' => [[
        'slug' => 'lyon',
        'name' => 'Lyon',
        'postal_code' => '69001',
        'country' => 'FR',
        'region' => 'Rhône',
        'latitude' => 45.764,
        'longitude' => 4.8357,
    ]]]);

    expect($this->getJson('/api/v1/marketplace/places?q=ajaccio')->json('data.0.region'))->toBe('Corse-du-Sud')
        ->and($this->getJson('/api/v1/marketplace/places?q=paris')->json('data.0.region'))->toBe('Paris')
        ->and($this->getJson('/api/v1/marketplace/places?q=ca')->assertOk()->json('data.*.region'))->each->not->toBeNull();
});

it('refuse un terme de lieu invalide', function (string $requete): void {
    $this->getJson("/api/v1/marketplace/places?{$requete}")->assertUnprocessable();
})->with(['q=a', 'q[]=ly', '']);
