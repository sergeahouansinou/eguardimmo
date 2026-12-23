<?php

declare(strict_types=1);

namespace App\Modules\Identity\Queries;

use App\Modules\Identity\Data\AccountInvitationData;
use App\Modules\Identity\Enums\AccountInvitationKind;
use App\Modules\Identity\Enums\OwnerInvitationStatus;
use App\Modules\Identity\Enums\TenantInvitationStatus;
use App\Modules\Identity\Models\OwnerInvitation;
use App\Modules\Identity\Models\TenantInvitation;
use App\Modules\Identity\Models\User;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;

/**
 * Invitations locataire et propriétaire adressées à une adresse confirmée, toutes organisations confondues : le filtre sur
 * l'adresse est la seule frontière, il ne doit jamais être omis.
 */
final readonly class ReceivedInvitations
{
    public const int EXPIRED_DAYS = 30;

    /**
     * La collation MySQL ignore la casse et les accents : l'égalité stricte se revérifie ici, la requête SQL ne suffit pas.
     */
    public static function sameEmail(?string $stored, string $account): bool
    {
        return $stored !== null && hash_equals(mb_strtolower(trim($account)), mb_strtolower(trim($stored)));
    }

    public function verifiedEmail(string $userId): ?string
    {
        $compte = User::query()->find($userId);

        return $compte === null || $compte->email_verified_at === null ? null : $compte->email;
    }

    /**
     * @return list<AccountInvitationData>
     */
    public function forEmail(string $email): array
    {
        $email = mb_strtolower(trim($email));
        $depuis = now()->subDays(self::EXPIRED_DAYS);

        $locataires = AcrossOrganizations::query(TenantInvitation::class)
            ->where('email', $email)
            ->where('status', TenantInvitationStatus::Pending)
            ->where('expires_at', '>', $depuis)
            ->get()
            ->filter(fn (TenantInvitation $invitation): bool => self::sameEmail($invitation->email, $email));
        $proprietaires = AcrossOrganizations::query(OwnerInvitation::class)
            ->where('email', $email)
            ->where('status', OwnerInvitationStatus::Pending)
            ->where('expires_at', '>', $depuis)
            ->get()
            ->filter(fn (OwnerInvitation $invitation): bool => self::sameEmail($invitation->email, $email));

        $noms = $this->names(array_values([...$locataires->pluck('invited_by_user_id')->all(), ...$proprietaires->pluck('invited_by_user_id')->all()]));

        $lignes = [];

        foreach ($locataires as $invitation) {
            $lignes[] = $this->tenantData($invitation, $noms[$invitation->invited_by_user_id] ?? null);
        }

        foreach ($proprietaires as $invitation) {
            $lignes[] = $this->ownerData($invitation, $noms[$invitation->invited_by_user_id] ?? null);
        }

        return $lignes;
    }

    public function tenant(string $id, string $email): ?TenantInvitation
    {
        $invitation = AcrossOrganizations::query(TenantInvitation::class)
            ->whereKey($id)
            ->where('email', mb_strtolower(trim($email)))
            ->where('status', TenantInvitationStatus::Pending)
            ->where('expires_at', '>', now()->subDays(self::EXPIRED_DAYS))
            ->first();

        return $invitation !== null && self::sameEmail($invitation->email, $email) ? $invitation : null;
    }

    public function owner(string $id, string $email): ?OwnerInvitation
    {
        $invitation = AcrossOrganizations::query(OwnerInvitation::class)
            ->whereKey($id)
            ->where('email', mb_strtolower(trim($email)))
            ->where('status', OwnerInvitationStatus::Pending)
            ->where('expires_at', '>', now()->subDays(self::EXPIRED_DAYS))
            ->first();

        return $invitation !== null && self::sameEmail($invitation->email, $email) ? $invitation : null;
    }

    public function tenantData(TenantInvitation $invitation, ?string $inviterName = null): AccountInvitationData
    {
        return new AccountInvitationData(
            id: $invitation->id,
            kind: AccountInvitationKind::Tenant,
            organizationName: $invitation->organization_name,
            inviterName: $inviterName ?? $this->names([$invitation->invited_by_user_id])[$invitation->invited_by_user_id] ?? null,
            role: null,
            expiresAt: CarbonImmutable::instance($invitation->expires_at),
            expired: $invitation->expires_at->isPast(),
        );
    }

    public function ownerData(OwnerInvitation $invitation, ?string $inviterName = null): AccountInvitationData
    {
        return new AccountInvitationData(
            id: $invitation->id,
            kind: AccountInvitationKind::Owner,
            organizationName: $invitation->organization_name,
            inviterName: $inviterName ?? $this->names([$invitation->invited_by_user_id])[$invitation->invited_by_user_id] ?? null,
            role: $invitation->role->value,
            expiresAt: CarbonImmutable::instance($invitation->expires_at),
            expired: $invitation->expires_at->isPast(),
        );
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function names(array $ids): array
    {
        if ($ids === []) {
            return [];
        }

        return User::query()->whereIn('id', array_values(array_unique($ids)))->pluck('name', 'id')->map(fn (mixed $nom): string => (string) $nom)->all();
    }
}
