<?php

declare(strict_types=1);

use App\Modules\Documents\Enums\FileCategory;
use App\Modules\Documents\Models\StoredFile;
use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\Queries\TenantCounts;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Properties\Models\Unit;
use App\Modules\Subscriptions\Enums\Feature;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasePartiesContext as PC;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Subscriptions\QuotaContext as Q;

const OCTETS_PAR_MEGAOCTET_USAGE = 1024 * 1024;

function urlUsage(Organization $org): string
{
    return "/api/v1/org/{$org->id}/subscription/usage";
}

/**
 * @return array<string, array{used: int, limit: int|null, unit: string}>
 */
function usageDe(mixed $test, Organization $org, ?User $compte = null): array
{
    $reponse = Q::comme($test, $compte ?? L::titulaire($org))->getJson(urlUsage($org))->assertOk();

    $lignes = [];
    foreach ($reponse->json('data') as $ligne) {
        $lignes[$ligne['feature']] = ['used' => $ligne['used'], 'limit' => $ligne['limit'], 'unit' => $ligne['unit']];
    }

    return $lignes;
}

function deposerFichier(Organization $org, int $octets): void
{
    L::dans($org, fn (): StoredFile => StoredFile::query()->create([
        'disk' => 'documents', 'path' => $org->id.'/usage/'.Str::uuid7()->toString().'.pdf', 'display_name' => 'usage.pdf', 'mime_type' => 'application/pdf',
        'size_bytes' => $octets, 'sha256' => hash('sha256', Str::random(8)), 'category' => FileCategory::Supporting,
    ]));
}

function archiver(Organization $org, object $modele): void
{
    L::dans($org, fn (): bool => $modele->forceFill(['archived_at' => now()])->save());
}

beforeEach(function (): void {
    Mail::fake();
    Carbon::setTestNow(Carbon::parse('2026-12-12 10:00:00', 'UTC'));
    Q::demarrer();
    $this->org = Q::organisation();
    $this->titulaire = L::titulaire($this->org);
    $this->autre = Q::organisation();
});

afterEach(function (): void {
    Carbon::setTestNow();
});

it('refuse 401 sans session et 404 à un non-membre ou au membre d’une autre organisation', function (): void {
    $this->getJson(urlUsage($this->org))->assertUnauthorized();

    Q::comme($this, L::titulaire($this->autre))->getJson(urlUsage($this->org))
        ->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    Q::comme($this, User::factory()->create())->getJson(urlUsage($this->org))
        ->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});

it('répond 404 subscription_not_found pour une organisation sans abonnement', function (): void {
    Q::sansAbonnement($this->org);

    Q::comme($this, $this->titulaire)->getJson(urlUsage($this->org))
        ->assertNotFound()->assertJsonPath('code', 'subscription_not_found');
});

it('laisse tout membre lire l’usage, y compris sans droit d’écriture', function (MemberRole $role): void {
    $membre = L::membre($this->org, $role);
    activerDeuxFacteurs($membre);

    Q::comme($this, $membre)->getJson(urlUsage($this->org))->assertOk()->assertJsonCount(6, 'data');
})->with([MemberRole::Owner, MemberRole::Admin, MemberRole::Manager, MemberRole::Accountant]);

it('renvoie une ligne par quota du plan Gratuit, limites comprises, sans les signatures', function (): void {
    Q::gratuit($this->org);

    Q::comme($this, $this->titulaire)->getJson(urlUsage($this->org))
        ->assertOk()
        ->assertExactJson(['data' => [
            ['feature' => 'properties', 'used' => 0, 'limit' => 1, 'unit' => 'count'],
            ['feature' => 'tenants', 'used' => 0, 'limit' => 2, 'unit' => 'count'],
            ['feature' => 'leases', 'used' => 0, 'limit' => 2, 'unit' => 'count'],
            ['feature' => 'inspections', 'used' => 0, 'limit' => 4, 'unit' => 'count'],
            ['feature' => 'storage_mb', 'used' => 0, 'limit' => 50, 'unit' => 'megabytes'],
            ['feature' => 'users', 'used' => 1, 'limit' => 1, 'unit' => 'count'],
        ]]);
});

it('renvoie une limite nulle pour un plan illimité', function (): void {
    $usage = usageDe($this, $this->org);

    expect(array_column($usage, 'limit'))->toBe([null, null, null, null, null, null])
        ->and($usage['users']['used'])->toBe(1);
});

it('suit une dérogation de limite', function (): void {
    Q::gratuit($this->org);
    Q::deroger($this->org, Feature::Properties, 10);

    expect(usageDe($this, $this->org)['properties']['limit'])->toBe(10);
});

it('compte les lots non archivés', function (): void {
    L::lot($this->org);
    L::lot($this->org);
    L::lot($this->org);
    archiver($this->org, L::lot($this->org));

    expect(usageDe($this, $this->org)['properties']['used'])->toBe(3);
});

it('compte les baux non archivés', function (): void {
    L::bail($this->org);
    L::bail($this->org);
    archiver($this->org, L::bail($this->org));

    expect(usageDe($this, $this->org)['leases']['used'])->toBe(2);
});

it('compte tous les états des lieux', function (): void {
    $bail = L::bail($this->org);
    L::dans($this->org, fn () => Inspection::factory()->count(3)->create(['lease_id' => $bail->id]));

    expect(usageDe($this, $this->org)['inspections']['used'])->toBe(3);
});

it('compte les membres, titulaire compris, sans les comptes supprimés', function (): void {
    L::membre($this->org, MemberRole::Manager);
    L::membre($this->org, MemberRole::Accountant);
    L::membre($this->org, MemberRole::Admin);
    L::dans($this->org, fn () => OrganizationMember::query()->where('role', MemberRole::Admin)->firstOrFail()->delete());

    expect(usageDe($this, $this->org)['users']['used'])->toBe(3);
});

it('compte les locataires distincts des baux brouillon ou signés non archivés', function (): void {
    $anne = L::partie($this->org)->id;
    $paul = L::partie($this->org)->id;
    $lea = L::partie($this->org)->id;
    $garant = L::partie($this->org)->id;
    $ancien = L::partie($this->org)->id;
    $archive = L::partie($this->org)->id;
    $resilie = L::partie($this->org)->id;

    $premier = L::bail($this->org);
    PC::ligne($this->org, $premier, ['party_id' => $anne]);
    PC::ligne($this->org, $premier, ['party_id' => $paul]);
    PC::ligne($this->org, $premier, ['party_id' => $garant, 'role' => LeasePartyRole::Guarantor]);
    PC::ligne($this->org, $premier, ['party_id' => $ancien, 'valid_to' => '2026-12-11']);

    $signe = L::bail($this->org, ['status' => LeaseStatus::Signed, 'signed_on' => '2026-01-01']);
    PC::ligne($this->org, $signe, ['party_id' => $anne]);
    PC::ligne($this->org, $signe, ['party_id' => $lea, 'valid_to' => '2027-06-30']);

    $archiveBail = L::bail($this->org);
    PC::ligne($this->org, $archiveBail, ['party_id' => $archive]);
    archiver($this->org, $archiveBail);

    $resilieBail = L::bail($this->org, ['status' => LeaseStatus::Terminated]);
    PC::ligne($this->org, $resilieBail, ['party_id' => $resilie]);

    expect(usageDe($this, $this->org)['tenants']['used'])->toBe(3);
});

it('arrondit le stockage au mégaoctet supérieur', function (array $fichiers, int $attendu): void {
    foreach ($fichiers as $octets) {
        deposerFichier($this->org, $octets);
    }

    $usage = usageDe($this, $this->org)['storage_mb'];

    expect($usage['used'])->toBe($attendu)->and($usage['unit'])->toBe('megabytes');
})->with([
    'aucun fichier' => [[], 0],
    'un mégaoctet pile' => [[OCTETS_PAR_MEGAOCTET_USAGE], 1],
    'un octet de plus' => [[OCTETS_PAR_MEGAOCTET_USAGE, 1], 2],
    'plusieurs fichiers' => [[OCTETS_PAR_MEGAOCTET_USAGE, 524288, 1], 2],
    'un seul octet' => [[1], 1],
]);

it('lit les mêmes compteurs que ceux qui refusent un dépassement', function (): void {
    L::lot($this->org);
    archiver($this->org, L::lot($this->org));
    L::bail($this->org);
    archiver($this->org, L::bail($this->org));
    L::dans($this->org, fn () => Inspection::factory()->create(['lease_id' => L::bail($this->org)->id]));
    L::membre($this->org, MemberRole::Manager);
    PC::ligne($this->org, L::bail($this->org));
    deposerFichier($this->org, 3 * OCTETS_PAR_MEGAOCTET_USAGE);

    $usage = usageDe($this, $this->org);
    $ressources = Q::ressources();

    expect($usage['properties']['used'])->toBe($ressources['lots']['compter']($this->org))
        ->and($usage['leases']['used'])->toBe($ressources['baux']['compter']($this->org))
        ->and($usage['inspections']['used'])->toBe($ressources['etats des lieux']['compter']($this->org))
        ->and($usage['users']['used'])->toBe($ressources['utilisateurs']['compter']($this->org))
        ->and($usage['tenants']['used'])->toBe(L::dans($this->org, fn (): int => app(TenantCounts::class)->distinct()))
        ->and($usage['storage_mb']['used'])->toBe(intdiv(L::dans($this->org, fn (): int => (int) StoredFile::query()->sum('size_bytes')), OCTETS_PAR_MEGAOCTET_USAGE));
});

it('ne compte jamais les données d’une autre organisation', function (): void {
    Q::gratuit($this->org);
    L::lot($this->org);
    L::bail($this->org);
    deposerFichier($this->org, 2 * OCTETS_PAR_MEGAOCTET_USAGE);

    $bailAutre = L::bail($this->autre);
    L::lot($this->autre);
    L::lot($this->autre);
    L::membre($this->autre, MemberRole::Manager);
    PC::ligne($this->autre, $bailAutre);
    L::dans($this->autre, fn () => Inspection::factory()->count(2)->create(['lease_id' => $bailAutre->id]));
    deposerFichier($this->autre, 7 * OCTETS_PAR_MEGAOCTET_USAGE);

    $usage = usageDe($this, $this->org);

    expect(array_column($usage, 'used'))->toBe([1, 0, 1, 0, 2, 1]);

    $usageAutre = usageDe($this, $this->autre);

    expect(array_column($usageAutre, 'used'))->toBe([2, 1, 1, 2, 7, 2]);
});
