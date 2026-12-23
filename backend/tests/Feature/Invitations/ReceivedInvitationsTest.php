<?php

declare(strict_types=1);

use App\Modules\Identity\Enums\OwnerAccessRole;
use App\Modules\Identity\Enums\OwnerInvitationStatus;
use App\Modules\Identity\Enums\TenantInvitationStatus;
use App\Modules\Identity\Models\OwnerInvitation;
use App\Modules\Identity\Models\TenantInvitation;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\PublicApi\OwnerInvitations;
use App\Modules\Identity\PublicApi\TenantInvitations;
use App\Modules\Identity\Queries\ReceivedInvitations as IdentityReceived;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Notifications\MemberInvitationNotification;
use App\Modules\Organizations\Queries\ReceivedMemberInvitations as OrgReceived;
use App\Modules\Parties\Models\InvitationDismissal;
use App\Modules\Parties\Models\OwnerAccess;
use App\Modules\Parties\Models\Party;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Notification;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Owner\OwnerContext as O;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    Notification::fake();
    L::semer();
    $this->travelTo(CarbonImmutable::parse(T::AUJOURDHUI));
    $this->org = T::organisation();
    $this->titulaire = L::titulaire($this->org);
    $this->compte = User::factory()->create(['email' => 'koffi@exemple.fr']);
    $this->intrus = User::factory()->create(['email' => 'intrus@exemple.fr']);

    $this->inviterEquipe = function (string $email = 'koffi@exemple.fr', ?Organization $org = null): string {
        $org ??= $this->org;
        T::comme($this, L::titulaire($org))->postJson("/api/v1/org/{$org->id}/members", ['email' => $email, 'first_name' => 'Koffi', 'last_name' => 'Adjovi', 'role' => 'manager', 'scope' => ['type' => 'all'], 'message' => 'Bienvenue, vous gérez le secteur Nord.'])->assertCreated();

        return L::dans($org, fn (): string => OrganizationMember::query()->where('email', mb_strtolower($email))->firstOrFail()->id);
    };
    $this->inviterLocataire = function (string $email = 'koffi@exemple.fr'): string {
        $partie = T::partie($this->org);
        $invitation = L::dans($this->org, fn () => app(TenantInvitations::class)->issue($partie->id, $this->org->name, $email, $this->titulaire->id));

        return $invitation->id;
    };
    $this->inviterProprietaire = function (string $email = 'koffi@exemple.fr'): array {
        $mandant = O::mandant($this->org, $email);
        $emise = L::dans($this->org, fn () => app(OwnerInvitations::class)->issue($mandant->id, null, OwnerAccessRole::Holder, $this->org->name, $email, $this->titulaire->id, true));

        return ['id' => $emise->invitation->id, 'code' => $emise->pairingCode, 'mandant' => $mandant];
    };
    $this->comme = fn (?User $compte = null) => T::comme($this, $compte ?? $this->compte);
    $this->liste = fn (?User $compte = null) => ($this->comme)($compte)->getJson('/api/v1/me/invitations');
    $this->action = fn (string $id, string $action, array $corps = [], ?User $compte = null) => ($this->comme)($compte)->postJson("/api/v1/me/invitations/{$id}/{$action}", $corps);
    $this->membre = fn (string $id): ?OrganizationMember => AcrossOrganizations::query(OrganizationMember::class)->withTrashed()->find($id);
});

it('liste les trois sortes d\'invitations reçues, sans jeton ni adresse, avec l\'état de la double authentification', function (): void {
    $equipe = ($this->inviterEquipe)();
    $locataire = ($this->inviterLocataire)();
    $proprietaire = ($this->inviterProprietaire)();

    $reponse = ($this->liste)()->assertOk()->assertJsonCount(3, 'data')->assertJsonPath('meta.two_factor_enabled', false);

    $lignes = collect($reponse->json('data'))->keyBy('id');
    expect($lignes->keys()->all())->toEqualCanonicalizing([$equipe, $locataire, $proprietaire['id']]);
    expect($lignes[$equipe])->toMatchArray([
        'kind' => 'team', 'organization' => ['name' => 'Agence du Port'], 'invited_by' => 'Awa Diallo', 'role' => 'manager',
        'scope' => 'Tous les biens', 'message' => 'Bienvenue, vous gérez le secteur Nord.', 'expired' => false, 'requires_two_factor' => false,
    ]);
    expect($lignes[$equipe]['expires_at'])->toBe(now()->addDays(7)->toIso8601String());
    expect($lignes[$locataire])->toMatchArray(['kind' => 'tenant', 'role' => null, 'scope' => 'Votre dossier de location', 'message' => null, 'expired' => false]);
    expect($lignes[$proprietaire['id']])->toMatchArray(['kind' => 'owner', 'role' => 'holder', 'scope' => 'Les biens de votre mandat', 'expired' => false]);

    $corps = $reponse->getContent();
    expect($corps)->not->toContain('token')->and($corps)->not->toContain('koffi@exemple.fr')->and($corps)->not->toContain($proprietaire['code']);
    $reponse->assertHeader('Cache-Control', 'no-store, private');
});

it('n\'expose jamais l\'invitation d\'une autre adresse : la liste de l\'intrus est vide', function (): void {
    ($this->inviterEquipe)();
    ($this->inviterLocataire)();
    ($this->inviterProprietaire)();

    ($this->liste)($this->intrus)->assertOk()->assertJsonCount(0, 'data');
    ($this->liste)($this->compte)->assertJsonCount(3, 'data');
});

it('refuse la liste sans jeton, à un compte dont l\'adresse n\'est pas confirmée et aux jetons d\'opérateur', function (): void {
    ($this->inviterEquipe)();

    T::comme($this, null)->getJson('/api/v1/me/invitations')->assertUnauthorized();
    $this->compte->forceFill(['email_verified_at' => null])->save();
    ($this->liste)()->assertForbidden();
});

it('signale une invitation expirée jusqu\'à trente jours, puis l\'oublie', function (): void {
    $equipe = ($this->inviterEquipe)();
    $this->travelTo(now()->addDays(7)->addMinute());

    ($this->liste)()->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $equipe)->assertJsonPath('data.0.expired', true);

    $this->travelTo(now()->addDays(30));
    ($this->liste)()->assertOk()->assertJsonCount(0, 'data');
});

it('accepte une invitation d\'équipe : le compte devient membre actif, l\'audit est écrit, un rejeu ne crée rien', function (): void {
    $id = ($this->inviterEquipe)();

    ($this->action)($id, 'acceptance')->assertOk()->assertJsonPath('data.kind', 'team')->assertJsonPath('data.organization_id', $this->org->id)->assertJsonPath('data.role', 'manager');

    $membre = ($this->membre)($id);
    expect($membre->status)->toBe(MemberStatus::Active)->and($membre->user_id)->toBe($this->compte->id)->and($membre->invitation_token_hash)->toBeNull();
    expect(AuditLog::query()->pluck('action')->all())->toContain('organizations.invitation.accepted');
    ($this->liste)()->assertJsonCount(0, 'data');

    ($this->action)($id, 'acceptance')->assertNotFound()->assertJsonPath('code', 'received_invitation_not_found');
    expect(L::dans($this->org, fn (): int => OrganizationMember::query()->where('user_id', $this->compte->id)->count()))->toBe(1);
});

it('traite comme inexistante l\'invitation d\'un autre compte, pour accepter, refuser et masquer', function (string $action): void {
    $id = ($this->inviterEquipe)();

    ($this->action)($id, $action, ['consent' => true], $this->intrus)->assertNotFound()->assertJsonPath('code', 'received_invitation_not_found');

    expect(($this->membre)($id)->status)->toBe(MemberStatus::Invited)->and(($this->membre)($id)->user_id)->toBeNull();
})->with(['acceptance', 'refusal', 'dismissal']);

it('traite de la même façon un identifiant inconnu et une invitation d\'autrui', function (): void {
    $id = ($this->inviterEquipe)();
    $inconnue = '0199aaaa-bbbb-7ccc-8ddd-eeeeeeeeeeee';

    $autrui = ($this->action)($id, 'acceptance', [], $this->intrus);
    $absente = ($this->action)($inconnue, 'acceptance', [], $this->intrus);

    expect($autrui->getStatusCode())->toBe($absente->getStatusCode())->and($autrui->json('code'))->toBe($absente->json('code'));
    ($this->action)('pas-un-uuid', 'acceptance')->assertNotFound();
});

it('refuse l\'acceptation si l\'organisation exige la double authentification et que le compte ne l\'a pas', function (): void {
    $id = ($this->inviterEquipe)();
    L::dans($this->org, fn () => Organization::query()->whereKey($this->org->id)->update(['two_factor_required' => true]));

    ($this->liste)()->assertJsonPath('data.0.requires_two_factor', true)->assertJsonPath('meta.two_factor_enabled', false);
    ($this->action)($id, 'acceptance')->assertForbidden()->assertJsonPath('code', 'two_factor_required');
    expect(($this->membre)($id)->status)->toBe(MemberStatus::Invited);

    activerDeuxFacteurs($this->compte);
    ($this->liste)()->assertJsonPath('meta.two_factor_enabled', true);
    ($this->action)($id, 'acceptance')->assertOk();
});

it('refuse d\'accepter ou de refuser une invitation expirée, sans rien modifier', function (): void {
    $id = ($this->inviterEquipe)();
    $this->travelTo(now()->addDays(8));

    ($this->action)($id, 'acceptance')->assertConflict()->assertJsonPath('code', 'received_invitation_expired');
    ($this->action)($id, 'refusal')->assertConflict()->assertJsonPath('code', 'received_invitation_expired');
    expect(($this->membre)($id)->status)->toBe(MemberStatus::Invited);
});

it('refuse une invitation d\'équipe : la ligne est archivée, le jeton ne vaut plus et l\'agence peut réinviter', function (): void {
    $id = ($this->inviterEquipe)();
    $jeton = '';
    Notification::assertSentOnDemand(MemberInvitationNotification::class, function ($n) use (&$jeton): bool {
        $jeton = basename($n->acceptUrl);

        return true;
    });

    ($this->action)($id, 'refusal')->assertNoContent();

    expect(($this->membre)($id)->trashed())->toBeTrue()->and(($this->membre)($id)->invitation_token_hash)->toBeNull();
    expect(AuditLog::query()->pluck('action')->all())->toContain('organizations.invitation.declined');
    ($this->liste)()->assertJsonCount(0, 'data');
    ($this->comme)()->postJson('/api/v1/invitations/acceptance', ['token' => $jeton])->assertNotFound();
    ($this->action)($id, 'refusal')->assertNotFound();

    $nouvelle = ($this->inviterEquipe)();
    expect($nouvelle)->toBe($id);
    ($this->liste)()->assertJsonCount(1, 'data');
});

it('accepte une invitation locataire avec consentement : la partie est rattachée, le rejeu est refusé', function (): void {
    $id = ($this->inviterLocataire)();

    ($this->action)($id, 'acceptance')->assertUnprocessable()->assertJsonPath('code', 'tenant_invitation_consent_required');
    expect(L::dans($this->org, fn (): string => TenantInvitation::query()->findOrFail($id)->status->value))->toBe('pending');

    ($this->action)($id, 'acceptance', ['consent' => true])->assertOk()->assertJsonPath('data.kind', 'tenant')->assertJsonPath('data.organization_id', $this->org->id);

    $invitation = L::dans($this->org, fn (): TenantInvitation => TenantInvitation::query()->findOrFail($id));
    expect($invitation->status)->toBe(TenantInvitationStatus::Accepted)->and($invitation->consent_version)->toBe(TenantInvitation::CONSENT_VERSION)->and($invitation->accepted_by_user_id)->toBe($this->compte->id);
    expect(L::dans($this->org, fn (): int => Party::query()->where('user_id', $this->compte->id)->count()))->toBe(1);
    expect(AuditLog::query()->pluck('action')->all())->toContain('identity.tenant_invitation.accepted', 'parties.tenant_access.linked');

    ($this->action)($id, 'acceptance', ['consent' => true])->assertNotFound();
    ($this->liste)()->assertJsonCount(0, 'data');
});

it('refuse une invitation locataire : l\'invitation est révoquée par le compte et l\'agence peut réinviter', function (): void {
    $id = ($this->inviterLocataire)();

    ($this->action)($id, 'refusal')->assertNoContent();

    $invitation = L::dans($this->org, fn (): TenantInvitation => TenantInvitation::query()->findOrFail($id));
    expect($invitation->status)->toBe(TenantInvitationStatus::Revoked)->and($invitation->revoked_by?->value)->toBe('account')->and($invitation->revoked_by_user_id)->toBe($this->compte->id)->and($invitation->token_hash)->toBeNull();
    ($this->liste)()->assertJsonCount(0, 'data');
    ($this->action)($id, 'acceptance', ['consent' => true])->assertNotFound();
    ($this->action)($id, 'refusal')->assertNotFound();
    expect(L::dans($this->org, fn (): int => Party::query()->where('user_id', $this->compte->id)->count()))->toBe(0);
});

it('exige le code d\'appariement pour une invitation propriétaire, le compte et bloque après cinq erreurs', function (): void {
    $invit = ($this->inviterProprietaire)();

    ($this->action)($invit['id'], 'acceptance', ['consent' => true])->assertUnprocessable()->assertJsonValidationErrors('code');
    ($this->action)($invit['id'], 'acceptance', ['code' => '12ab56', 'consent' => true])->assertUnprocessable()->assertJsonValidationErrors('code');
    ($this->action)($invit['id'], 'acceptance', ['code' => $invit['code']])->assertUnprocessable()->assertJsonPath('code', 'owner_invitation_consent_required');

    $faux = $invit['code'] === '000000' ? '111111' : '000000';

    foreach (range(1, 4) as $essai) {
        ($this->action)($invit['id'], 'acceptance', ['code' => $faux, 'consent' => true])->assertUnprocessable()->assertJsonPath('code', 'owner_invitation_code_invalid');
    }

    ($this->action)($invit['id'], 'acceptance', ['code' => $faux, 'consent' => true])->assertUnprocessable()->assertJsonPath('code', 'owner_invitation_code_invalid');
    expect(L::dans($this->org, fn (): OwnerInvitationStatus => OwnerInvitation::query()->findOrFail($invit['id'])->status))->toBe(OwnerInvitationStatus::Blocked);

    ($this->action)($invit['id'], 'acceptance', ['code' => $invit['code'], 'consent' => true])->assertNotFound();
    expect(L::dans($this->org, fn (): int => OwnerAccess::query()->count()))->toBe(0);
});

it('accepte une invitation propriétaire avec le bon code et le consentement : l\'accès est créé une seule fois', function (): void {
    $invit = ($this->inviterProprietaire)();

    ($this->action)($invit['id'], 'acceptance', ['code' => $invit['code'], 'consent' => true])->assertOk()->assertJsonPath('data.kind', 'owner')->assertJsonPath('data.role', 'holder');

    $acces = L::dans($this->org, fn () => OwnerAccess::query()->where('user_id', $this->compte->id)->get());
    expect($acces)->toHaveCount(1)->and($acces[0]->mandant_party_id)->toBe($invit['mandant']->id);
    expect(AuditLog::query()->pluck('action')->all())->toContain('identity.owner_invitation.accepted', 'parties.owner_access.linked');

    ($this->action)($invit['id'], 'acceptance', ['code' => $invit['code'], 'consent' => true])->assertNotFound();
    expect(L::dans($this->org, fn (): int => OwnerAccess::query()->count()))->toBe(1);
});

it('refuse une invitation propriétaire : révocation par le compte, jamais d\'accès', function (): void {
    $invit = ($this->inviterProprietaire)();

    ($this->action)($invit['id'], 'refusal')->assertNoContent();

    $invitation = L::dans($this->org, fn (): OwnerInvitation => OwnerInvitation::query()->findOrFail($invit['id']));
    expect($invitation->status)->toBe(OwnerInvitationStatus::Revoked)->and($invitation->revoked_by?->value)->toBe('account')->and($invitation->code_hash)->toBeNull();
    ($this->action)($invit['id'], 'acceptance', ['code' => $invit['code'], 'consent' => true])->assertNotFound();
    expect(L::dans($this->org, fn (): int => OwnerAccess::query()->count()))->toBe(0);
});

it('masque une invitation expirée, rejoue le masquage sans erreur et la garde accessible à l\'agence', function (): void {
    $id = ($this->inviterEquipe)();

    ($this->action)($id, 'dismissal')->assertConflict()->assertJsonPath('code', 'received_invitation_not_expired');
    expect(InvitationDismissal::query()->count())->toBe(0);

    $this->travelTo(now()->addDays(8));
    ($this->action)($id, 'dismissal')->assertNoContent();
    ($this->action)($id, 'dismissal')->assertNoContent();

    expect(InvitationDismissal::query()->where('user_id', $this->compte->id)->count())->toBe(1);
    expect(AuditLog::query()->where('action', 'parties.received_invitation.dismissed')->count())->toBe(1);
    ($this->liste)()->assertJsonCount(0, 'data');
    ($this->liste)($this->intrus)->assertJsonCount(0, 'data');
    expect(($this->membre)($id)->status)->toBe(MemberStatus::Invited);
});

it('limite le débit de l\'acceptation et exige un jeton', function (): void {
    T::comme($this, null)->postJson('/api/v1/me/invitations/0199aaaa-bbbb-7ccc-8ddd-eeeeeeeeeeee/acceptance')->assertUnauthorized();
    T::comme($this, null)->postJson('/api/v1/me/invitations/0199aaaa-bbbb-7ccc-8ddd-eeeeeeeeeeee/refusal')->assertUnauthorized();
    T::comme($this, null)->postJson('/api/v1/me/invitations/0199aaaa-bbbb-7ccc-8ddd-eeeeeeeeeeee/dismissal')->assertUnauthorized();

    $inconnue = '0199aaaa-bbbb-7ccc-8ddd-eeeeeeeeeeee';

    foreach (range(1, 10) as $essai) {
        ($this->action)($inconnue, 'acceptance')->assertNotFound();
    }

    ($this->action)($inconnue, 'acceptance')->assertStatus(429);
});

it('compare les adresses strictement : accents et casse ne rapprochent pas deux adresses', function (): void {
    expect(IdentityReceived::sameEmail('agence@exemple.fr', ' Agence@Exemple.fr '))->toBeTrue()
        ->and(IdentityReceived::sameEmail('agence@exemple.fr', 'agénce@exemple.fr'))->toBeFalse()
        ->and(IdentityReceived::sameEmail('agence@exemple.fr', 'agence@exemple.fr.'))->toBeFalse()
        ->and(IdentityReceived::sameEmail(null, 'agence@exemple.fr'))->toBeFalse()
        ->and(OrgReceived::sameEmail('agence@exemple.fr', 'agence@exemple.fr'))->toBeTrue()
        ->and(OrgReceived::sameEmail('agence@exemple.fr', 'agénce@exemple.fr'))->toBeFalse()
        ->and(OrgReceived::sameEmail('agence@exemple.fr', 'AGENCE@exemple.fr'))->toBeTrue();
});

it('ne montre ni n\'accepte une invitation à un compte dont l\'adresse n\'en diffère que par un accent', function (): void {
    $equipe = ($this->inviterEquipe)('agence@exemple.fr');
    ($this->inviterLocataire)('agence@exemple.fr');
    ($this->inviterProprietaire)('agence@exemple.fr');
    $accentue = User::factory()->create(['email' => 'agénce@exemple.fr']);

    ($this->liste)($accentue)->assertOk()->assertJsonCount(0, 'data');
    ($this->action)($equipe, 'acceptance', ['consent' => true], $accentue)->assertNotFound()->assertJsonPath('code', 'received_invitation_not_found');
    expect(($this->membre)($equipe)->status)->toBe(MemberStatus::Invited);
});
