<?php

declare(strict_types=1);

use App\Modules\Catalog\PublicApi\PlatformCatalog;
use App\Modules\Identity\Models\User;
use App\Modules\Properties\Models\Property;
use App\Modules\Properties\Models\Unit;
use App\Shared\Audit\AuditLog;
use App\Shared\Legacy\LegacyMappings;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyOrganizationsDatabase as AncienneOrganisation;
use Tests\Feature\Legacy\LegacyPropertiesDatabase as AncienBien;

beforeEach(function (): void {
    Storage::fake('local');
    app(PlatformCatalog::class)->seed();
    Ancienne::connect();
    Ancienne::users();
    AncienneOrganisation::tables();
    AncienBien::tables();
    AncienneOrganisation::country(1, 'BJ');
    Ancienne::user(1);
    AncienneOrganisation::agency(10);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
});

function reprendreBiens(): void
{
    foreach (['identity', 'organizations', 'properties'] as $module) {
        test()->artisan('legacy:import', ['module' => $module])->assertSuccessful();
    }
}

function correspondance(string $table, int $ancienId, string $cible): ?string
{
    return DB::table('legacy_mappings')
        ->where(['source_table' => $table, 'source_id' => (string) $ancienId, 'target' => $cible])
        ->value('target_id');
}

function dansOrganisationReprise(Closure $lecture): mixed
{
    return app(CurrentOrganization::class)->run((string) correspondance('agencies', 10, 'organization'), $lecture);
}

function bienRepris(int $ancienId): Property
{
    return dansOrganisationReprise(fn (): Property => Property::query()->findOrFail(correspondance('announces', $ancienId, 'property')));
}

/**
 * @return array<string, Unit> par référence
 */
function lotsRepris(int $ancienId): array
{
    return dansOrganisationReprise(fn (): array => Unit::query()
        ->where('property_id', correspondance('announces', $ancienId, 'property'))
        ->orderBy('reference')
        ->get()
        ->keyBy('reference')
        ->all());
}

function cleDeType(Unit $lot): string
{
    return (string) DB::table('terms')->where('id', $lot->unit_type_term_id)->value('key');
}

it('reprend un bien et son lot, lisibles par les routes du nouvel écran', function (): void {
    AncienBien::address(1, ['name' => 'Maison inventée', 'street' => '  12 rue des Essais ', 'locality' => 'Cotonou', 'iso_country_code' => 'bj', 'postal_code' => '01 BP 100', 'lat' => 6.36, 'lng' => 2.42]);
    AncienBien::announce(20, 1, ['address_id' => 1, 'room_number' => 3, 'bedroom_number' => 2, 'building_date' => '2015-06-01', 'superficie' => 90]);
    AncienBien::unit(30, 20, ['superficie' => 64.5, 'bathroom_number' => 1]);

    reprendreBiens();

    $bien = bienRepris(20);
    $lot = lotsRepris(20)['AUTO-U-20-30'];
    expect($bien->getAttribute('created_at')->toDateTimeString())->toBe('2024-05-06 08:00:00')
        ->and($bien->getAttribute('updated_at')->toDateTimeString())->toBe('2024-05-07 09:00:00')
        ->and($lot->getAttribute('created_at')->toDateTimeString())->toBe('2024-05-08 10:00:00')
        ->and($lot->surface_hundredths)->toBe(6450)
        ->and(cleDeType($lot))->toBe('apartment')
        ->and(correspondance('announce_units', 30, 'unit'))->toBe($lot->id)
        ->and(correspondance('announces', 20, 'unit'))->toBe($lot->id)
        ->and(AuditLog::query()->whereIn('action', ['properties.property.imported', 'properties.unit.imported'])->where('organization_id', $bien->organization_id)->count())->toBe(2);

    $titulaire = User::query()->sole();
    activerDeuxFacteurs($titulaire);
    $base = "/api/v1/org/{$bien->organization_id}";

    $this->actingAs($titulaire)->getJson("{$base}/properties")->assertOk()->assertJsonCount(1, 'data');
    $reponse = $this->actingAs($titulaire)->getJson("{$base}/properties/{$bien->id}")
        ->assertOk()
        ->assertJsonPath('data.name', 'Résidence essai 20')
        ->assertJsonPath('data.type', 'building')
        ->assertJsonPath('data.address.line1', '12 rue des Essais')
        ->assertJsonPath('data.address.city', 'Cotonou')
        ->assertJsonPath('data.address.country', 'BJ')
        ->assertJsonPath('data.address.postal_code', '01 BP 100')
        ->assertJsonPath('data.active_units_count', 1);
    expect($reponse->json('data.address'))->not->toHaveKeys(['lat', 'lng']);

    $this->actingAs($titulaire)->getJson("{$base}/units/{$lot->id}")
        ->assertOk()
        ->assertJsonPath('data.reference', 'AUTO-U-20-30')
        ->assertJsonPath('data.unit_type.key', 'apartment')
        ->assertJsonPath('data.characteristics.rooms', 3)
        ->assertJsonPath('data.characteristics.bedrooms', 2)
        ->assertJsonPath('data.characteristics.bathrooms', 1)
        ->assertJsonPath('data.characteristics.construction_year', 2015);
});

it('crée un lot par défaut pour un bien sans lot, sans doublon à la relance', function (): void {
    AncienBien::announce(20, 2, ['superficie' => 22, 'room_number' => 1]);

    reprendreBiens();
    reprendreBiens();

    $lots = lotsRepris(20);
    expect(array_keys($lots))->toBe(['ANN-20'])
        ->and($lots['ANN-20']->surface_hundredths)->toBe(2200)
        ->and($lots['ANN-20']->characteristics)->toBe(['rooms' => 1])
        ->and(correspondance('announces', 20, 'unit'))->toBe($lots['ANN-20']->id)
        ->and(DB::table('properties')->count())->toBe(1)
        ->and(DB::table('units')->count())->toBe(1)
        ->and(AncienneOrganisation::report()['counts']['announces → property'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0])
        ->and(AncienneOrganisation::report()['counts']['announces → unit'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0]);
});

it('ne désigne aucun lot quand le bien en a plusieurs et dédoublonne les références', function (): void {
    AncienBien::announce(20);
    AncienBien::unit(30, 20, ['reference' => 'Ch-A', 'unit_kind' => 'room']);
    AncienBien::unit(31, 20, ['reference' => 'CH-A', 'unit_kind' => 'room']);
    AncienBien::unit(32, 20, ['reference' => ' ']);

    reprendreBiens();

    $rapport = AncienneOrganisation::report();
    expect(array_keys(lotsRepris(20)))->toBe(['CH-A-31', 'Ch-A', 'LOT-32'])
        ->and(correspondance('announces', 20, 'unit'))->toBeNull()
        ->and($rapport['anomalies']['announce_units']['référence déjà portée par un autre lot du bien : suffixe ajouté'])->toBe(['31'])
        ->and($rapport['anomalies']['announce_units']['référence absente : référence de reprise attribuée'])->toBe(['32'])
        ->and($rapport['anomalies']['announce_units']['chambre de colocation : type du bien retenu et nom non repris, faute de type chambre'])->toBe(['30', '31'])
        ->and($rapport['anomalies']['announces']['référence de l\'annonce non conservée : les lots gardent la leur'])->toBe(['20']);
});

it('fait correspondre chaque ancien type de bien', function (int $ancienType, string $type, string $cle): void {
    AncienBien::announce(20, $ancienType);

    reprendreBiens();

    expect(bienRepris(20)->type->value)->toBe($type)
        ->and(cleDeType(lotsRepris(20)['ANN-20']))->toBe($cle);
})->with([
    'appartement' => [1, 'building', 'apartment'],
    'studio' => [2, 'building', 'studio'],
    'boutique' => [3, 'building', 'commercial_premises'],
    'villa' => [4, 'house', 'house'],
    'maison' => [5, 'house', 'house'],
    'terrain' => [6, 'building', 'land'],
    'loft' => [7, 'building', 'apartment'],
    'immeuble' => [8, 'building', 'apartment'],
    'restaurant' => [9, 'building', 'commercial_premises'],
    'hôtel' => [10, 'building', 'commercial_premises'],
    'maison individuelle' => [11, 'house', 'house'],
]);

it('reprend en immeuble une maison à plusieurs lots et signale les caractéristiques écartées', function (): void {
    AncienBien::announce(20, 4, ['stage_number' => 2, 'have_terrace' => true, 'owner_user_id' => 1, 'description' => 'Texte', 'price' => 500, 'living_room_number' => 1]);
    AncienBien::unit(30, 20);
    AncienBien::unit(31, 20);
    AncienBien::announce(21, 6, ['room_number' => 4, 'superficie' => 5_000_000]);
    Ancienne::insert('announce_images', ['id' => 90, 'announce_id' => 20, 'image' => 'photo.jpg']);
    Ancienne::insert('announce_images', ['id' => 91, 'announce_id' => 20, 'image' => 'reprise.jpg']);
    app(LegacyMappings::class)->remember('unit-photos', 'announce_images', 91, 'unit_photo', '0198c0de-0000-7000-8000-000000000091');

    reprendreBiens();

    $rapport = AncienneOrganisation::report();
    expect(bienRepris(20)->type->value)->toBe('building')
        ->and(lotsRepris(21)['ANN-21']->characteristics)->toBe([])
        ->and(lotsRepris(21)['ANN-21']->surface_hundredths)->toBeNull()
        ->and($rapport['anomalies']['announces']['maison à plusieurs lots : reprise en immeuble'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['étage non repris : à saisir sur le lot'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['terrasse non reprise'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['description non reprise : la fiche du bien n\'en porte pas'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['loyer, charges et dépôt annoncés non repris sur le bien'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['cuisines, salons et toilettes non repris : aucun champ sur le lot'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['propriétaire désigné non repris : à saisir comme détenteur du lot'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['pièces ou année non reprises : sans objet pour ce type de lot'])->toBe(['21'])
        ->and($rapport['anomalies']['announces']['surface hors limites : non reprise'])->toBe(['21'])
        ->and($rapport['anomalies']['announce_images']['photo pas encore reprise : lancer « files » puis « unit-photos »'])->toBe(['90']);
});

it('complète une adresse factice ou absente sans reprendre les coordonnées', function (): void {
    AncienBien::address(1, ['name' => 'Emplacement Essai', 'iso_country_code' => 'FR', 'postal_code' => 'N/A', 'lat' => 48.85, 'lng' => 2.29]);
    AncienBien::address(2, ['name' => 'Repère', 'thoroughfare' => 'Avenue Inventée', 'sub_thoroughfare' => '4', 'administrative_area' => 'Littoral', 'iso_country_code' => 'Bénin']);
    AncienBien::address(3, ['thoroughfare' => 'Rue Double', 'sub_thoroughfare' => 'Rue Double', 'sub_administrative_area' => 'Ouidah']);
    AncienBien::announce(20, 1, ['address_id' => 1]);
    AncienBien::announce(21, 1, ['address_id' => 2]);
    AncienBien::announce(22, 1, ['address_id' => 3]);
    AncienBien::announce(23);

    reprendreBiens();

    $rapport = AncienneOrganisation::report();
    expect(bienRepris(20)->address)->toBe(['line1' => 'Emplacement Essai', 'line2' => null, 'postal_code' => '', 'city' => 'Non renseignée', 'country' => 'FR'])
        ->and(bienRepris(21)->address)->toBe(['line1' => '4 Avenue Inventée', 'line2' => null, 'postal_code' => '', 'city' => 'Littoral', 'country' => 'BJ'])
        ->and(bienRepris(22)->address['line1'])->toBe('Rue Double')
        ->and(bienRepris(22)->address['city'])->toBe('Ouidah')
        ->and(bienRepris(23)->address)->toBe(['line1' => 'Non renseignée', 'line2' => null, 'postal_code' => '', 'city' => 'Non renseignée', 'country' => 'BJ'])
        ->and($rapport['anomalies']['announces']['adresse générée automatiquement par l\'ancienne application : à vérifier'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['pays d\'une adresse générée différent de celui de l\'agence : à vérifier'])->toBe(['20'])
        ->and($rapport['anomalies']['announces']['ville absente : adresse à compléter'])->toBe(['20', '23'])
        ->and($rapport['anomalies']['announces']['rue absente : adresse à compléter'])->toBe(['23']);

    $bien = bienRepris(20);
    $titulaire = User::query()->sole();
    activerDeuxFacteurs($titulaire);
    $this->actingAs($titulaire)->getJson("/api/v1/org/{$bien->organization_id}/properties/{$bien->id}")
        ->assertOk()
        ->assertJsonPath('data.address.postal_code', '');
});

it('archive un bien supprimé avec ses lots et rejette les biens sans type ni organisation', function (): void {
    AncienBien::announce(20, 1, ['deleted_at' => '2025-03-01 00:00:00']);
    AncienBien::unit(30, 20);
    AncienBien::announce(21, 5, ['deleted_at' => '2025-03-02 00:00:00']);
    AncienBien::announce(22, 12);
    AncienBien::announce(23, 1, ['agency_id' => 99]);
    AncienBien::announce(24);
    AncienBien::unit(31, 24, ['reference' => 'ANCIEN', 'deleted_at' => '2025-02-01 00:00:00']);

    reprendreBiens();

    $rapport = AncienneOrganisation::report();
    expect(bienRepris(20)->archived_at?->toDateTimeString())->toBe('2025-03-01 00:00:00')
        ->and(lotsRepris(20)['AUTO-U-20-30']->archived_at?->toDateTimeString())->toBe('2025-03-01 00:00:00')
        ->and(lotsRepris(21)['ANN-21']->archived_at?->toDateTimeString())->toBe('2025-03-02 00:00:00')
        ->and(lotsRepris(24)['ANCIEN']->archived_at?->toDateTimeString())->toBe('2025-02-01 00:00:00')
        ->and(lotsRepris(24)['ANN-24']->archived_at)->toBeNull()
        ->and(correspondance('announces', 24, 'unit'))->toBe(lotsRepris(24)['ANN-24']->id)
        ->and(DB::table('properties')->count())->toBe(3)
        ->and($rapport['rejections']['announces'])->toBe([
            'type de bien inconnu' => ['22'],
            'organisation non reprise' => ['23'],
        ]);
});
