<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Models\Party;
use App\Shared\Audit\AuditLog;
use App\Shared\Legacy\LegacyImportRegistry;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyOrganizationsDatabase as AncienneOrganisation;
use Tests\Feature\Legacy\LegacyPartiesDatabase as AncienneFiche;

beforeEach(function (): void {
    Storage::fake('local');
    Ancienne::connect();
    Ancienne::users();
    AncienneOrganisation::tables();
    AncienneFiche::tables();
    AncienneOrganisation::country(1, 'BJ');
    Ancienne::user(1);
    AncienneOrganisation::agency(10);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
});

function reprendreFiches(): void
{
    foreach (['identity', 'organizations', 'parties'] as $module) {
        test()->artisan('legacy:import', ['module' => $module])->assertSuccessful();
    }
}

function reprendreRattachements(): void
{
    test()->artisan('legacy:import', ['module' => 'tenant-links'])->assertSuccessful();
}

function cibleReprise(string $table, int $ancienId, string $cible): ?string
{
    return DB::table('legacy_mappings')
        ->where(['source_table' => $table, 'source_id' => (string) $ancienId, 'target' => $cible])
        ->value('target_id');
}

function ficheReprise(int $ancienId): Party
{
    return app(CurrentOrganization::class)->run(
        (string) cibleReprise('agencies', 10, 'organization'),
        fn (): Party => Party::query()->with('contactPoints')->findOrFail(cibleReprise('tenants', $ancienId, 'party')),
    );
}

it('reprend une fiche locataire, lisible par la route du nouvel écran', function (): void {
    Ancienne::user(2, ['firstname' => ' Koffi ', 'lastname' => 'Essai', 'email' => 'Koffi@Exemple.test', 'telephone' => '+229 01 97 00 00 00', 'lang' => 'en']);
    AncienneFiche::tenant(5, 2);

    reprendreFiches();

    $fiche = ficheReprise(5);
    expect($fiche->display_name)->toBe('Koffi Essai')
        ->and($fiche->user_id)->toBeNull()
        ->and($fiche->language)->toBe('en')
        ->and($fiche->getAttribute('created_at')->toDateTimeString())->toBe('2024-04-02 14:00:00')
        ->and($fiche->getAttribute('updated_at')->toDateTimeString())->toBe('2024-04-03 15:00:00')
        ->and($fiche->contactPoints)->toHaveCount(2)
        ->and(AuditLog::query()->where('action', 'parties.party.imported')->count())->toBe(1)
        ->and(json_encode(AuditLog::query()->where('action', 'parties.party.imported')->sole()->metadata))->not->toContain('Koffi');

    $titulaire = User::query()->where('email', 'compte1@exemple.test')->sole();
    activerDeuxFacteurs($titulaire);
    $base = "/api/v1/org/{$fiche->organization_id}/parties";

    $this->actingAs($titulaire)->getJson($base)->assertOk()->assertJsonCount(1, 'data');
    $this->actingAs($titulaire)->getJson("{$base}/{$fiche->id}")
        ->assertOk()
        ->assertJsonPath('data.kind', 'person')
        ->assertJsonPath('data.last_name', 'Essai')
        ->assertJsonPath('data.first_name', 'Koffi')
        ->assertJsonPath('data.has_account', false)
        ->assertJsonPath('data.contact_points.0.is_primary', true)
        ->assertJsonFragment(['value' => 'koffi@exemple.test'])
        ->assertJsonFragment(['value' => '+2290197000000']);
});

it('archive une fiche supprimée, garde le nom d\'un compte rejeté et signale les écarts', function (): void {
    Ancienne::user(2, ['email' => 'pas-une-adresse', 'telephone' => 'inconnu', 'firstname' => 'Sans', 'lastname' => '', 'lang' => 'es', 'address' => 'Rue inventée']);
    Ancienne::user(3, ['email' => 'parti@exemple.test-3-deleted', 'deleted_at' => '2025-01-10 00:00:00']);
    Ancienne::user(4, ['firstname' => 'Maison', 'lastname' => 'Inventée', 'email' => null]);
    AncienneFiche::tenant(5, 2);
    AncienneFiche::tenant(6, 3, valeurs: ['deleted_at' => '2025-01-11 00:00:00']);
    AncienneFiche::tenant(7, 4, valeurs: ['tenant_is_company' => true, 'is_active' => false, 'ifu' => '0000000000000']);
    Ancienne::insert('user_announce', ['id' => 80, 'garant_lastname' => 'Garant']);
    Ancienne::insert('user_announce', ['id' => 81]);

    reprendreFiches();

    $rapport = AncienneOrganisation::report();
    expect(ficheReprise(5)->last_name)->toBe('Sans')
        ->and(ficheReprise(5)->first_name)->toBeNull()
        ->and(ficheReprise(5)->language)->toBe('fr')
        ->and(ficheReprise(5)->address)->toBeNull()
        ->and(ficheReprise(5)->contactPoints)->toHaveCount(0)
        ->and(ficheReprise(6)->archived_at?->toDateTimeString())->toBe('2025-01-11 00:00:00')
        ->and(ficheReprise(6)->contactPoints)->toHaveCount(0)
        ->and(ficheReprise(7)->company_name)->toBe('Maison Inventée')
        ->and(ficheReprise(7)->last_name)->toBeNull()
        ->and($rapport['anomalies']['tenants']['adresse e-mail invalide : non reprise'])->toBe(['5'])
        ->and($rapport['anomalies']['tenants']['adresse e-mail d\'un compte supprimé : non reprise'])->toBe(['6'])
        ->and($rapport['anomalies']['tenants']['numéro de téléphone invalide : non repris'])->toBe(['5'])
        ->and($rapport['anomalies']['tenants']['nom de famille absent : le prénom en tient lieu'])->toBe(['5'])
        ->and($rapport['anomalies']['tenants']['identifiant fiscal non repris : à ressaisir sur la fiche'])->toBe(['7'])
        ->and($rapport['anomalies']['user_announce']['garant saisi sur la location : non repris, à créer à la main'])->toBe(['80']);
});

it('rejette les fiches sans organisation, sans utilisateur ou sans nom, sans doublon à la relance', function (): void {
    Ancienne::user(2);
    Ancienne::user(3, ['firstname' => '', 'lastname' => ' ']);
    AncienneFiche::tenant(5, 2);
    AncienneFiche::tenant(6, 2, 99);
    AncienneFiche::tenant(7, 99);
    AncienneFiche::tenant(8, 3);

    reprendreFiches();
    reprendreFiches();

    $rapport = AncienneOrganisation::report();
    expect(DB::table('parties')->count())->toBe(1)
        ->and(DB::table('contact_points')->count())->toBe(1)
        ->and($rapport['counts']['tenants → party'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 3])
        ->and($rapport['rejections']['tenants'])->toBe([
            'organisation non reprise' => ['6'],
            'utilisateur absent de l\'ancienne base' => ['7'],
            'ni nom ni prénom' => ['8'],
        ]);
});

it('ne rattache aucun compte sans demande explicite', function (): void {
    expect(app(LegacyImportRegistry::class)->modules(withOptional: false))->not->toContain('tenant-links')
        ->and(app(LegacyImportRegistry::class)->modules())->toContain('tenant-links');
});

it('rattache le compte désigné par l\'ancienne application, une seule fois', function (): void {
    Ancienne::user(2);
    AncienneFiche::tenant(5, 2);
    reprendreFiches();

    reprendreRattachements();
    reprendreRattachements();

    $compte = User::query()->where('email', 'compte2@exemple.test')->sole();
    $fiche = ficheReprise(5);
    $audit = AuditLog::query()->where('action', 'parties.tenant_access.linked')->sole();
    expect($fiche->user_id)->toBe($compte->id)
        ->and($fiche->getAttribute('updated_at')->toDateTimeString())->toBe('2024-04-03 15:00:00')
        ->and($audit->metadata)->toMatchArray(['source' => 'legacy_import', 'legacy_id' => 5])
        ->and($audit->organization_id)->toBe($fiche->organization_id)
        ->and(cibleReprise('tenants', 5, 'account_link'))->toBe($fiche->id);

    $this->actingAs($compte)->getJson('/api/v1/tenant/links')->assertOk()->assertJsonCount(1, 'data');
});

it('rejette les rattachements interdits', function (): void {
    foreach ([2, 3, 4, 5] as $id) {
        Ancienne::user($id);
    }
    Ancienne::user(3 + 10, ['email' => 'parti@exemple.test-13-deleted', 'deleted_at' => '2025-01-10 00:00:00']);
    Ancienne::user(20, ['email' => null]);
    AncienneFiche::tenant(5, 2);
    AncienneFiche::tenant(6, 2);
    AncienneFiche::tenant(7, 13);
    AncienneFiche::tenant(8, 20);
    AncienneFiche::tenant(9, 3, valeurs: ['tenant_is_company' => true]);
    AncienneFiche::tenant(10, 4, valeurs: ['deleted_at' => '2025-01-11 00:00:00']);
    AncienneFiche::tenant(11, 5, 99);
    reprendreFiches();

    reprendreRattachements();

    expect(DB::table('parties')->whereNotNull('user_id')->count())->toBe(1)
        ->and(AncienneOrganisation::report()['rejections']['tenants'])->toBe([
            'compte déjà rattaché à une autre fiche de l\'organisation' => ['6'],
            'compte non repris ou supprimé' => ['7', '8'],
            'société : l\'espace locataire est réservé aux personnes' => ['9'],
            'fiche archivée ou anonymisée' => ['10'],
            'fiche non reprise' => ['11'],
        ]);
});
