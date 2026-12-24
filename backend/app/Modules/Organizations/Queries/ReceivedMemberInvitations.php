<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Organizations\Data\ReceivedMemberInvitationData;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Enums\ScopeType;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

/**
 * Invitations d'équipe adressées à une adresse confirmée, toutes organisations confondues : le filtre sur l'adresse est la
 * seule frontière, il ne doit jamais être omis.
 */
final class ReceivedMemberInvitations
{
    public const int EXPIRED_DAYS = 30;

    /**
     * @return list<ReceivedMemberInvitationData>
     */
    public function forEmail(string $email): array
    {
        $membres = $this->base($email)->orderBy('invited_at')->get()
            ->filter(fn (OrganizationMember $membre): bool => self::sameEmail($membre->email, $email));

        return array_values($membres->map(fn (OrganizationMember $membre): ReceivedMemberInvitationData => $this->data($membre))->all());
    }

    public function one(string $id, string $email): ?OrganizationMember
    {
        $membre = $this->base($email)->whereKey($id)->first();

        return $membre !== null && self::sameEmail($membre->email, $email) ? $membre : null;
    }

    /**
     * La collation MySQL ignore la casse et les accents : l'égalité stricte se revérifie ici, la requête SQL ne suffit pas.
     */
    public static function sameEmail(?string $stored, string $account): bool
    {
        return $stored !== null && hash_equals(mb_strtolower(trim($account)), mb_strtolower(trim($stored)));
    }

    public function data(OrganizationMember $membre): ReceivedMemberInvitationData
    {
        $organisation = Organization::query()->find($membre->organization_id);
        $invitant = $membre->invited_by_user_id === null ? null : AcrossOrganizations::query(OrganizationMember::class)
            ->where('organization_id', $membre->organization_id)
            ->where('user_id', $membre->invited_by_user_id)
            ->first();
        $expiration = CarbonImmutable::instance($membre->invitation_expires_at ?? now());

        return new ReceivedMemberInvitationData(
            id: $membre->id,
            organizationId: $membre->organization_id,
            organizationName: $organisation === null ? '' : $organisation->name,
            inviterName: $invitant === null ? null : trim($invitant->first_name.' '.$invitant->last_name),
            role: $membre->role,
            scopeLabel: $this->scope($membre),
            message: $membre->message,
            expiresAt: $expiration,
            expired: $expiration->isPast(),
            requiresTwoFactor: $organisation !== null && $organisation->two_factor_required,
        );
    }

    /**
     * @return Builder<OrganizationMember>
     */
    private function base(string $email): Builder
    {
        return AcrossOrganizations::query(OrganizationMember::class)
            ->where('email', mb_strtolower(trim($email)))
            ->where('status', MemberStatus::Invited)
            ->whereNull('user_id')
            ->whereNotNull('invitation_expires_at')
            ->where('invitation_expires_at', '>', now()->subDays(self::EXPIRED_DAYS));
    }

    private function scope(OrganizationMember $membre): string
    {
        if ($membre->scope_type === ScopeType::All) {
            return 'Tous les biens';
        }

        $nombre = count($membre->scope_property_ids ?? []);

        return $nombre === 1 ? '1 bien sélectionné' : $nombre.' biens sélectionnés';
    }
}
