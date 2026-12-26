<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingPhoto;
use App\Modules\Listings\Support\ListingPhotoRules;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyFilesDatabase as Fichiers;
use Tests\Feature\Legacy\LegacyRentalDatabase as Location;
use Tests\Feature\Listings\MarketplaceContext as M;

beforeEach(function (): void {
    Location::prepare();
    Storage::fake(ListingPhotoRules::DISK);
    $this->racine = Fichiers::prepare();

    Schema::connection('legacy')->table('announces', function (Blueprint $t): void {
        foreach (['title', 'description', 'paid_per', 'created_at', 'updated_at', 'deleted_at'] as $colonne) {
            $t->text($colonne)->nullable();
        }
        foreach (['price', 'charges', 'security_deposit', 'superficie'] as $colonne) {
            $t->double($colonne)->default(0);
        }
        foreach (['type_immovable_id', 'address_id', 'room_number', 'bedroom_number'] as $colonne) {
            $t->integer($colonne)->default(0);
        }
        foreach (['is_published', 'wifi', 'have_parking', 'free_parking', 'have_terrace'] as $colonne) {
            $t->boolean($colonne)->default(false);
        }
    });
    Ancienne::table('addresses', function (Blueprint $t): void {
        $t->unsignedBigInteger('id')->primary();
        foreach (['name', 'street', 'iso_country_code', 'locality', 'sub_locality', 'sub_administrative_area'] as $colonne) {
            $t->string($colonne)->nullable();
        }
    });
    Ancienne::insert('addresses', ['id' => 1, 'name' => 'Emplacement privé', 'street' => '12 rue Secrète', 'iso_country_code' => '70077', 'locality' => 'Abomey Calavi', 'sub_locality' => 'Zogbadjè']);

    $this->agence = Location::agency('BJ');
});

afterEach(function (): void {
    File::deleteDirectory($this->racine);
});

/**
 * @param  array<string, mixed>  $valeurs
 */
function publierAncienne(int $id = 10, array $valeurs = []): void
{
    DB::connection('legacy')->table('announces')->where('id', $id)->update([
        'title' => 'Studio  meublé', 'description' => "Calme\r\net <b>lumineux</b>", 'paid_per' => 'mois', 'price' => 45000, 'security_deposit' => 90000,
        'superficie' => 25, 'type_immovable_id' => 12, 'address_id' => 1, 'room_number' => 4, 'bedroom_number' => 1,
        'is_published' => true, 'wifi' => true, 'have_parking' => true, 'free_parking' => true,
        'created_at' => '2025-05-06 08:00:00', 'updated_at' => '2025-05-07 09:00:00',
        ...$valeurs,
    ]);
}

function reprendreAnnonces(): void
{
    test()->artisan('legacy:import', ['module' => 'listings'])->assertSuccessful();
}

/**
 * @return list<Listing>
 */
function annoncesReprises(string $organisation): array
{
    return app(CurrentOrganization::class)->run($organisation, fn (): array => Listing::query()->orderBy('created_at')->get()->all());
}

it('publie l\'annonce et ses photos dans SeBook, sans rue ni doublon à la relance', function (): void {
    publierAncienne();
    Fichiers::file($this->racine, 'public-uploads/announces/salon.png', Fichiers::png(200));
    Fichiers::file($this->racine, 'public-uploads/announces/cuisine.png', Fichiers::png(100));
    Ancienne::insert('announce_images', ['id' => 6, 'announce_id' => 10, 'image' => 'cuisine.png']);
    Ancienne::insert('announce_images', ['id' => 5, 'announce_id' => 10, 'image' => 'salon.png']);

    reprendreAnnonces();
    reprendreAnnonces();

    $annonce = annoncesReprises($this->agence['org']->id)[0];
    $photos = ListingPhoto::query()->orderBy('position')->get();
    $cible = fn (int $image): string => (string) DB::table('legacy_mappings')->where('source_table', 'announce_images')->where('source_id', (string) $image)->where('target', 'listing_photo')->value('target_id');

    expect(annoncesReprises($this->agence['org']->id))->toHaveCount(1)
        ->and($annonce->unit_id)->toBe($this->agence['unit']->id)
        ->and($annonce->published_at?->toDateTimeString())->toBe('2025-05-06 08:00:00')
        ->and($photos->pluck('id')->all())->toBe([$cible(5), $cible(6)])
        ->and(Location::lastReport()['counts']['announces → listing'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0])
        ->and(Location::lastReport()['counts']['announce_images → listing_photo'])->toBe(['imported' => 0, 'existing' => 2, 'rejected' => 0]);

    $fiche = $this->getJson("/api/v1/marketplace/listings/{$annonce->public_ref}")->assertOk()
        ->assertJsonPath('data.title', 'Studio meublé')
        ->assertJsonPath('data.description', "Calme\net lumineux")
        ->assertJsonPath('data.kind', 'long_term')
        ->assertJsonPath('data.category', 'studio')
        ->assertJsonPath('data.price', ['amount' => 45000, 'currency' => 'XOF'])
        ->assertJsonPath('data.price_unit', 'month')
        ->assertJsonPath('data.city', ['slug' => 'abomey-calavi', 'name' => 'Abomey-Calavi', 'postal_code' => null])
        ->assertJsonPath('data.neighbourhood', 'Zogbadjè')
        ->assertJsonPath('data.capacity', 2)
        ->assertJsonPath('data.rooms', 4)
        ->assertJsonPath('data.area_m2', 25)
        ->assertJsonPath('data.amenities', ['wifi', 'parking']);

    expect($fiche->getContent())->not->toContain('Secrète')->not->toContain('Emplacement');

    $this->getJson('/api/v1/marketplace/listings?place=abomey-calavi')->assertOk()->assertJsonCount(1, 'data');
    $this->get(ListingPhotoRules::url($annonce->public_ref, $photos[0]->id))->assertOk()->assertHeader('Content-Type', 'image/png');
});

it('reprend un prix à la nuitée en centimes et la commune de l\'échelon supérieur', function (): void {
    $agence = Location::agency('FR', 2);
    Ancienne::insert('addresses', ['id' => 2, 'iso_country_code' => 'BJ', 'locality' => 'Godomey', 'sub_administrative_area' => 'Abomey-Calavi']);
    publierAncienne(20, ['paid_per' => 'nuitée', 'price' => 65.5, 'type_immovable_id' => 11, 'bedroom_number' => 3, 'address_id' => 2]);

    reprendreAnnonces();
    $annonce = annoncesReprises($agence['org']->id)[0];

    expect([$annonce->kind->value, $annonce->price_unit->value, $annonce->price_minor, $annonce->currency])->toBe(['short_stay', 'night', 6550, 'EUR'])
        ->and([$annonce->category->value, $annonce->capacity, $annonce->neighbourhood])->toBe(['house', 6, 'Godomey'])
        ->and($annonce->city_id)->toBe(M::ville('abomey-calavi')->id);
});

it('laisse en brouillon, invisible du public, une annonce sans commune connue ni chambre', function (): void {
    Ancienne::insert('addresses', ['id' => 2, 'iso_country_code' => 'BJ', 'locality' => 'Paris']);
    publierAncienne(10, ['address_id' => 2, 'bedroom_number' => 0]);

    reprendreAnnonces();
    $annonce = annoncesReprises($this->agence['org']->id)[0];

    expect($annonce->status)->toBe(ListingStatus::Draft)
        ->and($annonce->published_at)->toBeNull()
        ->and($annonce->missingForPublication())->toBe(['city_id', 'capacity'])
        ->and(Location::lastReport()['anomalies']['announces'])->toHaveKey('annonce laissée en brouillon, à compléter : city_id, capacity');
    $this->getJson("/api/v1/marketplace/listings/{$annonce->public_ref}")->assertNotFound();
});

it('rejette vente, local commercial et périodicité inconnue, et ignore les annonces retirées', function (array $valeurs, ?string $motif): void {
    publierAncienne(10, $valeurs);

    reprendreAnnonces();

    expect(annoncesReprises($this->agence['org']->id))->toBe([])
        ->and(Location::lastReport()['rejections']['announces'] ?? [])->toBe($motif === null ? [] : [$motif => ['10']]);
})->with([
    'vente' => [['type_announce_id' => 1], 'annonce de vente : SeBook ne publie que des locations'],
    'boutique' => [['type_immovable_id' => 8], 'type de bien sans catégorie dans SeBook'],
    'périodicité' => [['paid_per' => 'an'], 'périodicité du prix inconnue'],
    'non publiée' => [['is_published' => false], null],
    'supprimée' => [['deleted_at' => '2025-06-01 00:00:00'], null],
]);

it('ne remplace pas une annonce déjà créée sur le lot et signale une photo absente', function (): void {
    publierAncienne();
    $agence = Location::agency('BJ', 2);
    publierAncienne(20, ['type_announce_id' => 3, 'bedroom_number' => 4]);
    Ancienne::insert('announce_images', ['id' => 7, 'announce_id' => 20, 'image' => 'perdue.png']);
    $existante = app(CurrentOrganization::class)->run($this->agence['org']->id, fn (): Listing => Listing::factory()->create(['unit_id' => $this->agence['unit']->id]));

    reprendreAnnonces();

    $colocation = annoncesReprises($agence['org']->id);
    $rapport = Location::lastReport();

    expect(array_column(annoncesReprises($this->agence['org']->id), 'id'))->toBe([$existante->id])
        ->and($rapport['counts']['announces → listing'])->toBe(['imported' => 1, 'existing' => 0, 'rejected' => 1])
        ->and($rapport['rejections']['announce_images'])->toBe(['fichier absent de la reprise' => ['7']])
        ->and([$colocation[0]->category->value, $colocation[0]->capacity, $colocation[0]->status])->toBe(['shared', 4, ListingStatus::Published]);
});
