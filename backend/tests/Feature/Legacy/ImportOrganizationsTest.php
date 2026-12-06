<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Queue;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Tests\Feature\Legacy\LegacyDatabase as Ancienne;
use Tests\Feature\Legacy\LegacyOrganizationsDatabase as AncienneOrganisation;

beforeEach(function (): void {
    Storage::fake('local');
    Ancienne::connect();
    Ancienne::users();
    AncienneOrganisation::tables();
    AncienneOrganisation::country(1, 'BJ');
});

function reprendreOrganisations(): void
{
    test()->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();
    test()->artisan('legacy:import', ['module' => 'organizations'])->assertSuccessful();
}

function organisationReprise(int $ancienId): Organization
{
    $identifiant = DB::table('legacy_mappings')
        ->where(['source_table' => 'agencies', 'source_id' => (string) $ancienId, 'target' => 'organization'])
        ->value('target_id');

    return Organization::query()->findOrFail($identifiant);
}

/**
 * @return array<string, string>
 */
function rolesRepris(Organization $organisation): array
{
    return app(CurrentOrganization::class)->run($organisation->id, fn (): array => OrganizationMember::query()
        ->orderBy('email')
        ->get()
        ->mapWithKeys(fn (OrganizationMember $m): array => [$m->email => $m->role->value.':'.$m->status->value])
        ->all());
}

it('reprend une agence et ses membres, lisibles par les routes du nouvel écran', function (): void {
    Ancienne::user(1, ['firstname' => 'Awa', 'lastname' => 'Titulaire']);
    Ancienne::user(2);
    Ancienne::user(3);
    AncienneOrganisation::agency(10, ['name' => '  Agence des Essais ']);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
    AncienneOrganisation::collaborator(2, 10, 2, ['super_admin']);
    AncienneOrganisation::collaborator(3, 10, 3, ['technician']);

    reprendreOrganisations();

    $organisation = organisationReprise(10);
    expect($organisation->created_at?->toDateTimeString())->toBe('2024-03-10 09:00:00')
        ->and($organisation->updated_at?->toDateTimeString())->toBe('2024-05-02 11:00:00')
        ->and(substr($organisation->id, 0, 8))->toBe(substr((string) Str::uuid7(Carbon::parse('2024-03-10 09:00:00')), 0, 8))
        ->and(rolesRepris($organisation))->toBe([
            'compte1@exemple.test' => 'owner:active',
            'compte2@exemple.test' => 'admin:active',
            'compte3@exemple.test' => 'manager:active',
        ])
        ->and(AuditLog::query()->where('action', 'organizations.organization.imported')->count())->toBe(1)
        ->and(AuditLog::query()->where('action', 'organizations.member.imported')->where('organization_id', $organisation->id)->count())->toBe(3)
        ->and(DB::table('subscriptions')->count())->toBe(0);

    $titulaire = User::query()->where('email', 'compte1@exemple.test')->sole();
    activerDeuxFacteurs($titulaire);

    $this->actingAs($titulaire)->getJson("/api/v1/org/{$organisation->id}")
        ->assertOk()
        ->assertJsonPath('data.name', 'Agence des Essais')
        ->assertJsonPath('data.kind', 'agency')
        ->assertJsonPath('data.country', 'BJ')
        ->assertJsonPath('data.currency', 'XOF');

    $this->actingAs($titulaire)->getJson("/api/v1/org/{$organisation->id}/members")
        ->assertOk()
        ->assertJsonCount(3, 'data');
});

it('ne déclenche ni événement métier, ni notification, ni job', function (): void {
    Ancienne::user(1);
    AncienneOrganisation::agency(10);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
    $this->artisan('legacy:import', ['module' => 'identity'])->assertSuccessful();

    $emis = [];
    Event::listen('App\\Modules\\*', function (string $nom) use (&$emis): void {
        $emis[] = $nom;
    });
    Notification::fake();
    Queue::fake();

    $this->artisan('legacy:import', ['module' => 'organizations'])->assertSuccessful();

    expect($emis)->toBe([]);
    Notification::assertNothingSent();
    Queue::assertNothingPushed();
});

it('ne crée aucun doublon à la relance', function (): void {
    Ancienne::user(1);
    AncienneOrganisation::agency(10);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);

    reprendreOrganisations();
    reprendreOrganisations();

    expect(Organization::query()->count())->toBe(1)
        ->and(DB::table('organization_members')->count())->toBe(1)
        ->and(AuditLog::query()->where('action', 'organizations.member.imported')->count())->toBe(1)
        ->and(AncienneOrganisation::report()['counts']['collaborators → member'])->toBe(['imported' => 0, 'existing' => 1, 'rejected' => 0]);
});

it('rejette un pays fermé, un type inconnu et une agence sans compte repris, avec leurs collaborateurs', function (): void {
    AncienneOrganisation::country(2, 'ZZ');
    Ancienne::user(1);
    Ancienne::user(9, ['email' => 'pas-une-adresse']);
    AncienneOrganisation::agency(10, ['country_id' => 2]);
    AncienneOrganisation::agency(11, ['kind' => 'autre']);
    AncienneOrganisation::agency(12, ['owner_id' => 9, 'created_by' => 9]);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);

    reprendreOrganisations();

    $rapport = AncienneOrganisation::report();
    expect(Organization::query()->count())->toBe(0)
        ->and($rapport['rejections']['agencies'])->toBe([
            'pays absent ou non ouvert dans la nouvelle application' => ['10'],
            'type d\'agence inconnu' => ['11'],
            'ni le compte du titulaire ni celui du créateur n\'a été repris' => ['12'],
        ])
        ->and($rapport['rejections']['collaborators'])->toBe(['organisation non reprise' => ['1']]);
});

it('pose la suspension avec un motif provisoire signalé', function (): void {
    Ancienne::user(1);
    AncienneOrganisation::agency(10, ['is_suspended' => true, 'suspended_at' => '2025-02-01 07:00:00']);
    AncienneOrganisation::collaborator(1, 10, 1);

    reprendreOrganisations();

    $organisation = organisationReprise(10);
    expect($organisation->suspended_at?->toDateTimeString())->toBe('2025-02-01 07:00:00')
        ->and($organisation->suspension_reason?->value)->toBe('security')
        ->and(AncienneOrganisation::report()['anomalies']['agencies'])
        ->toHaveKey('agence suspendue sans motif dans l\'ancienne application : motif « security » posé, à confirmer');
});

it('signale les collaborateurs écartés et désactive les comptes supprimés', function (): void {
    foreach ([1, 2, 3, 4, 6] as $id) {
        Ancienne::user($id);
    }
    Ancienne::user(5, ['email' => 'parti@exemple.test-5-deleted', 'deleted_at' => '2025-01-10 00:00:00']);
    AncienneOrganisation::agency(10);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
    AncienneOrganisation::collaborator(2, 10, 2, ['property_owner']);
    AncienneOrganisation::collaborator(3, 10, 3);
    AncienneOrganisation::collaborator(4, 10, 4, ['admin', 'property_manager'], ['is_active' => false]);
    AncienneOrganisation::collaborator(5, 10, 5, ['property_manager']);
    AncienneOrganisation::collaborator(6, 10, 6, ['admin'], ['deleted_at' => '2024-07-01 00:00:00']);
    AncienneOrganisation::collaborator(7, 10, 99, ['admin']);
    AncienneOrganisation::collaborator(8, 10, 1, ['admin']);

    reprendreOrganisations();

    $roles = rolesRepris(organisationReprise(10));
    $rapport = AncienneOrganisation::report();
    expect($roles)->toHaveCount(3)
        ->and($roles['compte1@exemple.test'])->toBe('owner:active')
        ->and($roles['compte4@exemple.test'])->toBe('admin:disabled')
        ->and(collect($roles)->values()->filter(fn (string $r): bool => $r === 'manager:disabled'))->toHaveCount(1)
        ->and($rapport['anomalies']['collaborators']['ancien rôle propriétaire : pas de membre créé'])->toBe(['2'])
        ->and($rapport['anomalies']['collaborators']['collaborateur sans rôle : non repris'])->toBe(['3'])
        ->and($rapport['anomalies']['collaborators']['collaborateur supprimé : non repris'])->toBe(['6'])
        ->and($rapport['anomalies']['collaborators']['plusieurs rôles : le plus élevé est retenu'])->toBe(['4'])
        ->and($rapport['anomalies']['collaborators']['compte supprimé : membre désactivé'])->toBe(['5'])
        ->and($rapport['rejections']['collaborators'])->toBe([
            'compte non repris' => ['7'],
            'compte déjà membre de l\'organisation' => ['8'],
        ]);
});

it('ne garde que le titulaire d\'un bailleur autonome et signale titulaires multiples et absents', function (): void {
    Ancienne::user(1);
    Ancienne::user(2);
    Ancienne::user(9, ['email' => null]);
    AncienneOrganisation::agency(10, ['kind' => 'individual']);
    AncienneOrganisation::agency(11);
    AncienneOrganisation::agency(12, ['owner_id' => 9, 'created_by' => 2]);
    AncienneOrganisation::collaborator(1, 10, 1, ['super_admin']);
    AncienneOrganisation::collaborator(2, 10, 2, ['admin']);
    AncienneOrganisation::collaborator(3, 11, 1);
    AncienneOrganisation::collaborator(4, 12, 2, ['super_admin']);

    reprendreOrganisations();

    $rapport = AncienneOrganisation::report();
    expect(rolesRepris(organisationReprise(10)))->toBe(['compte1@exemple.test' => 'owner:active'])
        ->and(organisationReprise(10)->kind->value)->toBe('individual')
        ->and(rolesRepris(organisationReprise(12)))->toBe(['compte2@exemple.test' => 'admin:active'])
        ->and($rapport['anomalies']['agencies']['titulaire de plusieurs organisations reprises : à vérifier'])->toBe(['10', '11'])
        ->and($rapport['anomalies']['agencies']['organisation sans titulaire actif'])->toBe(['12'])
        ->and($rapport['anomalies']['agencies']['compte du titulaire non repris : organisation rattachée au compte de son créateur'])->toBe(['12'])
        ->and($rapport['anomalies']['collaborators']['bailleur autonome : seul le titulaire est membre, collaborateur non repris'])->toBe(['2']);
});
