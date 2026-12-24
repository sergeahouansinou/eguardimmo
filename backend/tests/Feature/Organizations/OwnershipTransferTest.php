<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Notifications\Enums\NotificationType;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Models\OrganizationOwnershipTransferEvent;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Database\QueryException;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Documents\DocumentsContext as D;
use Tests\Feature\Notifications\NotificationsContext as N;
use Tests\Feature\Owner\OwnerContext;
use Tests\Feature\Parties\PartiesContext as P;

beforeEach(function (): void {
    Mail::fake();
    config(['notifications.push.driver' => 'fake']);
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->destinataire = D::membre($this->org, MemberRole::Admin);
    activerDeuxFacteurs($this->destinataire);
    $this->tiers = D::membre($this->org, MemberRole::Manager);
    $this->autreOrg = D::organisation();
    $this->base = "/api/v1/org/{$this->org->id}/ownership-transfer";
});

function membreDe(mixed $test, User $compte): OrganizationMember
{
    return app(CurrentOrganization::class)->run($test->org->id, fn (): OrganizationMember => OrganizationMember::query()->where('user_id', $compte->id)->sole());
}

function lancer(mixed $test, ?User $destinataire = null, array $corps = []): TestResponse
{
    P::sessionAgence($test, $test->titulaire);

    return $test->postJson($test->base, ['member_id' => membreDe($test, $destinataire ?? $test->destinataire)->id, ...$corps]);
}

function ouvrir(mixed $test): string
{
    $id = lancer($test)->assertCreated()->json('data.id');
    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);

    return $id;
}

function comme(mixed $test, User $compte): mixed
{
    auth()->forgetGuards();
    app()->forgetInstance(CurrentOrganization::class);

    $test->flushSession();

    return $test->actingAs($compte, 'web')->withHeaders(OwnerContext::ORIGINE);
}

function transfert(string $id): OrganizationOwnershipTransfer
{
    return OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->findOrFail($id);
}

function roles(mixed $test): array
{
    return app(CurrentOrganization::class)->run($test->org->id, fn (): array => OrganizationMember::query()->pluck('role', 'user_id')->map(fn (MemberRole $role): string => $role->value)->all());
}

it('lance un transfert vers un membre actif et l\'annonce au destinataire', function (): void {
    $reponse = lancer($this, corps: ['reason' => 'Départ à la retraite du titulaire'])->assertCreated()
        ->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.viewer', 'owner')
        ->assertJsonPath('data.can_respond', false)
        ->assertJsonPath('data.organization.id', $this->org->id)
        ->assertJsonPath('data.organization.stats', null)
        ->assertJsonPath('data.from.email', $this->titulaire->email)
        ->assertJsonPath('data.to.email', $this->destinataire->email)
        ->assertJsonPath('data.reason', 'Départ à la retraite du titulaire')
        ->assertJsonPath('data.responded_at', null);

    $transfert = transfert($reponse->json('data.id'));

    expect($transfert->status)->toBe(OwnershipTransferStatus::Pending)
        ->and($transfert->expires_at->equalTo($transfert->initiated_at->copy()->addDays(7)))->toBeTrue()
        ->and(roles($this)[$this->titulaire->id])->toBe('owner');

    $evenement = OrganizationOwnershipTransferEvent::query()->withoutGlobalScopes()->where('transfer_id', $transfert->id)->sole();
    expect($evenement->kind->value)->toBe('initiated')->and($evenement->ip_hash)->toHaveLength(64)->and($evenement->actor_user_id)->toBe($this->titulaire->id);
    expect(AuditLog::query()->where('action', 'organizations.ownership_transfer.initiated')->count())->toBe(1);

    $notification = N::premiere($this->destinataire, NotificationType::AccountOwnershipTransferRequested);
    expect($notification->link)->toBe("/transfert-propriete/{$transfert->id}")->and(N::nombre($this->titulaire))->toBe(0);
});

it('répond 401 sans jeton sur chaque route du transfert', function (string $methode, string $chemin): void {
    $this->{$methode.'Json'}(str_replace(['{org}', '{id}'], [$this->org->id, fake()->uuid()], $chemin))->assertUnauthorized();
})->with([
    ['post', '/api/v1/org/{org}/ownership-transfer'],
    ['get', '/api/v1/org/{org}/ownership-transfer'],
    ['delete', '/api/v1/org/{org}/ownership-transfer'],
    ['get', '/api/v1/me/ownership-transfers'],
    ['get', '/api/v1/me/ownership-transfers/{id}'],
    ['post', '/api/v1/me/ownership-transfers/{id}/acceptance'],
    ['post', '/api/v1/me/ownership-transfers/{id}/refusal'],
]);

it('refuse tout autre rôle que le titulaire et tout non-membre', function (): void {
    foreach ([$this->destinataire, $this->tiers] as $compte) {
        P::sessionAgence($this, $compte);
        $this->postJson($this->base, ['member_id' => membreDe($this, $this->tiers)->id])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
        $this->getJson($this->base)->assertForbidden();
        $this->deleteJson($this->base)->assertForbidden();
    }

    P::sessionAgence($this, D::titulaire($this->autreOrg));
    $this->getJson($this->base)->assertNotFound();
    $this->postJson($this->base, ['member_id' => membreDe($this, $this->tiers)->id])->assertNotFound();

    expect(OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('exige une preuve de double authentification récente pour lancer', function (): void {
    comme($this, $this->titulaire);

    $this->postJson($this->base, ['member_id' => membreDe($this, $this->destinataire)->id])->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    expect(OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('valide le corps du lancement', function (array $corps, string $champ): void {
    P::sessionAgence($this, $this->titulaire);

    $this->postJson($this->base, [...['member_id' => membreDe($this, $this->destinataire)->id], ...$corps])
        ->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'identifiant absent' => [['member_id' => null], 'member_id'],
    'identifiant non uuid' => [['member_id' => 'abc'], 'member_id'],
    'motif avec balise' => [['reason' => '<b>x</b>'], 'reason'],
    'motif trop long' => [['reason' => str_repeat('a', 501)], 'reason'],
]);

it('refuse un destinataire qui n\'est pas un autre membre actif avec la double authentification', function (): void {
    P::sessionAgence($this, $this->titulaire);

    $this->postJson($this->base, ['member_id' => membreDe($this, $this->titulaire)->id])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_recipient_invalid');
    $this->postJson($this->base, ['member_id' => fake()->uuid()])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_recipient_invalid');
    $this->postJson($this->base, ['member_id' => membreDe($this, $this->tiers)->id])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_recipient_two_factor_required');

    $etranger = D::membre($this->autreOrg, MemberRole::Admin);
    activerDeuxFacteurs($etranger);
    $idEtranger = app(CurrentOrganization::class)->run($this->autreOrg->id, fn (): string => OrganizationMember::query()->where('user_id', $etranger->id)->sole()->id);
    $this->postJson($this->base, ['member_id' => $idEtranger])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_recipient_invalid');

    app(CurrentOrganization::class)->run($this->org->id, fn () => OrganizationMember::query()->where('user_id', $this->destinataire->id)->update(['status' => MemberStatus::Disabled]));
    $this->postJson($this->base, ['member_id' => membreDe($this, $this->destinataire)->id])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_recipient_invalid');

    expect(OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->count())->toBe(0);
});

it('n\'ouvre qu\'un transfert à la fois par organisation, et libère la place à l\'annulation', function (): void {
    ouvrir($this);

    lancer($this)->assertConflict()->assertJsonPath('code', 'ownership_transfer_already_open');

    P::sessionAgence($this, $this->titulaire);
    $this->deleteJson($this->base)->assertOk()->assertJsonPath('data.status', 'cancelled');
    lancer($this)->assertCreated();

    expect(OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->where('status', 'pending')->count())->toBe(1);
});

it('garantit en base qu\'un second transfert en attente est impossible', function (): void {
    ouvrir($this);
    $premier = OrganizationOwnershipTransfer::query()->withoutGlobalScopes()->sole();

    expect(fn () => DB::table('organization_ownership_transfers')->insert([
        ...collect($premier->getAttributes())->except(['id'])->all(),
        'id' => fake()->uuid(),
    ]))->toThrow(QueryException::class);
});

it('remplace un transfert expiré non encore balayé au lancement suivant', function (): void {
    $ancien = ouvrir($this);
    $this->travel(8)->days();

    lancer($this)->assertCreated();

    expect(transfert($ancien)->status)->toBe(OwnershipTransferStatus::Expired)
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferExpired))->toBe(1);
});

it('montre à l\'organisation le dernier transfert, ou rien', function (): void {
    P::sessionAgence($this, $this->titulaire);
    $this->getJson($this->base)->assertOk()->assertJsonPath('data', null);

    $id = ouvrir($this);
    P::sessionAgence($this, $this->titulaire);
    $this->getJson($this->base)->assertOk()->assertJsonPath('data.id', $id)->assertJsonPath('data.status', 'pending');
});

it('annule : le destinataire est prévenu et ne peut plus répondre', function (): void {
    $id = ouvrir($this);
    P::sessionAgence($this, $this->titulaire);
    $this->deleteJson($this->base)->assertOk();

    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Cancelled)
        ->and(N::nombre($this->destinataire, NotificationType::AccountOwnershipTransferCancelled))->toBe(1);

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertConflict()->assertJsonPath('code', 'ownership_transfer_not_pending');

    P::sessionAgence($this, $this->titulaire);
    $this->deleteJson($this->base)->assertNotFound()->assertJsonPath('code', 'ownership_transfer_not_found');
});

it('ne laisse lire un transfert qu\'à son destinataire et à son titulaire d\'origine', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire);
    $this->getJson('/api/v1/me/ownership-transfers')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $id)->assertJsonPath('data.0.viewer', 'recipient')->assertJsonPath('data.0.can_respond', true);
    $this->getJson("/api/v1/me/ownership-transfers/{$id}")->assertOk()->assertJsonPath('data.to.email', $this->destinataire->email);

    comme($this, $this->titulaire)->getJson("/api/v1/me/ownership-transfers/{$id}")->assertOk()->assertJsonPath('data.viewer', 'owner')->assertJsonPath('data.can_respond', false);

    foreach ([$this->tiers, D::titulaire($this->autreOrg)] as $intrus) {
        comme($this, $intrus);
        $this->getJson('/api/v1/me/ownership-transfers')->assertOk()->assertJsonCount(0, 'data');
        $this->getJson("/api/v1/me/ownership-transfers/{$id}")->assertNotFound()->assertJsonPath('code', 'ownership_transfer_not_found');
        $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertNotFound()->assertJsonPath('code', 'ownership_transfer_not_found');
        $this->postJson("/api/v1/me/ownership-transfers/{$id}/refusal", [])->assertNotFound()->assertJsonPath('code', 'ownership_transfer_not_found');
    }

    comme($this, $this->titulaire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertNotFound();
    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending);
});

it('transfère la propriété à l\'acceptation : un seul titulaire, l\'ancien devient administrateur', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])
        ->assertOk()->assertJsonPath('data.status', 'accepted')->assertJsonPath('data.can_respond', false)->assertJsonPath('data.viewer', 'recipient');

    $roles = roles($this);
    expect($roles[$this->destinataire->id])->toBe('owner')
        ->and($roles[$this->titulaire->id])->toBe('admin')
        ->and(array_count_values($roles)['owner'])->toBe(1)
        ->and(transfert($id)->responded_at)->not->toBeNull()
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferAccepted))->toBe(1)
        ->and(OrganizationOwnershipTransferEvent::query()->withoutGlobalScopes()->where('transfer_id', $id)->pluck('kind')->map(fn ($k) => $k->value)->sort()->values()->all())->toBe(['accepted', 'initiated'])
        ->and(AuditLog::query()->where('action', 'organizations.ownership_transfer.roles_swapped')->count())->toBe(1);

    P::sessionAgence($this, $this->destinataire);
    $this->getJson($this->base)->assertOk()->assertJsonPath('data.status', 'accepted');
});

it('rejoue une acceptation sans rien refaire', function (): void {
    $id = ouvrir($this);
    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertOk();
    $avant = roles($this);

    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertOk()->assertJsonPath('data.status', 'accepted');

    expect(roles($this))->toBe($avant)
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferAccepted))->toBe(1)
        ->and(AuditLog::query()->where('action', 'organizations.ownership_transfer.roles_swapped')->count())->toBe(1);
});

it('refuse un mauvais mot de passe sans rien changer', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire);
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'mauvais'])->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_password_invalid');
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", [])->assertUnprocessable()->assertJsonValidationErrors('password');

    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending)->and(roles($this)[$this->titulaire->id])->toBe('owner')
        ->and(AuditLog::query()->where('action', 'auth.reauthentication.failed')->count())->toBe(1);
});

it('limite les essais de mot de passe', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire);
    foreach (range(1, 5) as $essai) {
        $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'mauvais'])->assertUnprocessable();
    }

    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertStatus(429);
    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending);
});

it('bloque le compte après dix échecs sur l\'heure, même avec le bon mot de passe', function (): void {
    $id = ouvrir($this);
    comme($this, $this->destinataire);

    foreach (range(1, 10) as $essai) {
        $this->withoutMiddleware(ThrottleRequests::class)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'mauvais']);
    }

    $this->withoutMiddleware(ThrottleRequests::class)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertStatus(429)->assertHeader('Retry-After');
    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending);
});

it('refuse l\'acceptation à un compte sans mot de passe', function (): void {
    $id = ouvrir($this);
    $this->destinataire->forceFill(['password' => null])->save();

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])
        ->assertUnprocessable()->assertJsonPath('code', 'ownership_transfer_password_unavailable');
});

it('refuse l\'acceptation d\'un transfert expiré et le passe à expiré', function (): void {
    $id = ouvrir($this);
    $this->travel(8)->days();

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])
        ->assertConflict()->assertJsonPath('code', 'ownership_transfer_expired');

    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Expired)
        ->and(roles($this)[$this->titulaire->id])->toBe('owner')
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferExpired))->toBe(1);

    $this->getJson("/api/v1/me/ownership-transfers/{$id}")->assertOk()->assertJsonPath('data.status', 'expired')->assertJsonPath('data.can_respond', false);
});

it('affiche « expiré » dès l\'échéance, avant le passage de la commande', function (): void {
    $id = ouvrir($this);
    $this->travel(8)->days();

    comme($this, $this->destinataire)->getJson("/api/v1/me/ownership-transfers/{$id}")->assertOk()->assertJsonPath('data.status', 'expired')->assertJsonPath('data.can_respond', false);
    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending);
});

it('refuse l\'acceptation quand le destinataire a perdu sa double authentification ou que l\'organisation est suspendue', function (): void {
    $id = ouvrir($this);

    $this->destinataire->forceFill(['two_factor_confirmed_at' => null])->save();
    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertForbidden()->assertJsonPath('code', 'two_factor_required');

    activerDeuxFacteurs($this->destinataire);
    $this->org->forceFill(['suspended_at' => now(), 'suspension_reason' => 'fraud'])->save();
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertForbidden()->assertJsonPath('code', 'organization_suspended');

    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending)->and(roles($this)[$this->titulaire->id])->toBe('owner');
});

it('refuse un transfert devenu périmé quand le destinataire a été désactivé', function (): void {
    $id = ouvrir($this);
    app(CurrentOrganization::class)->run($this->org->id, fn () => OrganizationMember::query()->where('user_id', $this->destinataire->id)->update(['status' => MemberStatus::Disabled]));

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertConflict()->assertJsonPath('code', 'ownership_transfer_stale');

    expect(roles($this)[$this->titulaire->id])->toBe('owner');
});

it('refuse un transfert avec ou sans raison, prévient le titulaire et rejoue sans effet', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/refusal", ['reason' => 'Je ne souhaite pas reprendre l\'agence'])
        ->assertOk()->assertJsonPath('data.status', 'refused')->assertJsonPath('data.refusal_reason', 'Je ne souhaite pas reprendre l\'agence');
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/refusal", [])->assertOk()->assertJsonPath('data.status', 'refused');

    expect(roles($this)[$this->titulaire->id])->toBe('owner')
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferRefused))->toBe(1);

    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertConflict()->assertJsonPath('code', 'ownership_transfer_not_pending');

    P::sessionAgence($this, $this->titulaire);
    lancer($this)->assertCreated();
});

it('refuse un motif de refus hors liste blanche et ne refuse pas un transfert accepté', function (): void {
    $id = ouvrir($this);

    comme($this, $this->destinataire)->postJson("/api/v1/me/ownership-transfers/{$id}/refusal", ['reason' => '<script>'])->assertUnprocessable()->assertJsonValidationErrors('reason');
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/acceptance", ['password' => 'password'])->assertOk();
    $this->postJson("/api/v1/me/ownership-transfers/{$id}/refusal", [])->assertConflict()->assertJsonPath('code', 'ownership_transfer_not_pending');

    expect(roles($this)[$this->destinataire->id])->toBe('owner');
});

it('passe à expirés les transferts échus, une seule fois, et prévient le titulaire', function (): void {
    $id = ouvrir($this);

    Artisan::call('organizations:expire-ownership-transfers');
    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Pending);

    $this->travel(8)->days();
    Artisan::call('organizations:expire-ownership-transfers');
    Artisan::call('organizations:expire-ownership-transfers');

    expect(transfert($id)->status)->toBe(OwnershipTransferStatus::Expired)
        ->and(OrganizationOwnershipTransferEvent::query()->withoutGlobalScopes()->where('transfer_id', $id)->where('kind', 'expired')->count())->toBe(1)
        ->and(N::nombre($this->titulaire, NotificationType::AccountOwnershipTransferExpired))->toBe(1)
        ->and(OrganizationOwnershipTransferEvent::query()->withoutGlobalScopes()->where('kind', 'expired')->sole()->actor_user_id)->toBeNull();
});

it('protège le journal et le transfert de toute modification par la base', function (): void {
    $id = ouvrir($this);
    $evenement = OrganizationOwnershipTransferEvent::query()->withoutGlobalScopes()->where('transfer_id', $id)->sole();

    expect(fn () => DB::table('organization_ownership_transfer_events')->where('id', $evenement->id)->update(['kind' => 'accepted']))->toThrow(QueryException::class)
        ->and(fn () => DB::table('organization_ownership_transfer_events')->where('id', $evenement->id)->delete())->toThrow(QueryException::class)
        ->and(fn () => DB::table('organization_ownership_transfers')->where('id', $id)->update(['to_user_id' => $this->tiers->id]))->toThrow(QueryException::class)
        ->and(fn () => DB::table('organization_ownership_transfers')->where('id', $id)->delete())->toThrow(QueryException::class);
});
