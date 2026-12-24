<?php

declare(strict_types=1);

namespace App\Modules\Parties\Queries;

use App\Modules\Identity\Data\AccountInvitationData;
use App\Modules\Identity\Enums\AccountInvitationKind;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\PublicApi\AccountInvitations;
use App\Modules\Organizations\Data\ReceivedMemberInvitationData;
use App\Modules\Organizations\PublicApi\MemberInvitations;
use App\Modules\Parties\Data\ReceivedInvitationData;
use App\Modules\Parties\Enums\ReceivedInvitationKind;
use App\Modules\Parties\Models\InvitationDismissal;

/**
 * Invitations reçues par un compte : équipe d'agence, propriétaire mandant et locataire, regroupées. L'adresse confirmée du
 * compte est la seule clé de lecture côté sources ; les invitations masquées par le compte sont écartées de la liste.
 */
final readonly class ReceivedInvitations
{
    public function __construct(
        private MemberInvitations $equipe,
        private AccountInvitations $comptes,
    ) {}

    /**
     * En attente d'abord (échéance la plus proche en tête), puis les expirées (la plus récente en tête).
     *
     * @return list<ReceivedInvitationData>
     */
    public function listFor(User $user): array
    {
        $masquees = InvitationDismissal::query()->where('user_id', $user->id)->pluck('invitation_id')->all();

        $lignes = array_values(array_filter(
            $this->all($user),
            fn (ReceivedInvitationData $ligne): bool => ! in_array($ligne->id, $masquees, true),
        ));

        usort($lignes, function (ReceivedInvitationData $a, ReceivedInvitationData $b): int {
            if ($a->expired !== $b->expired) {
                return $a->expired ? 1 : -1;
            }

            return $a->expired ? $b->expiresAt <=> $a->expiresAt : $a->expiresAt <=> $b->expiresAt;
        });

        return $lignes;
    }

    /**
     * Masquées comprises : le masquage se rejoue sans erreur.
     */
    public function find(User $user, string $id): ?ReceivedInvitationData
    {
        $equipe = $this->equipe->find($user, $id);

        if ($equipe !== null) {
            return $this->fromTeam($equipe);
        }

        $compte = $this->comptes->find($user->id, $id);

        return $compte === null ? null : $this->fromAccount($compte);
    }

    /**
     * @return list<ReceivedInvitationData>
     */
    private function all(User $user): array
    {
        return [
            ...array_map($this->fromTeam(...), $this->equipe->receivedBy($user)),
            ...array_map($this->fromAccount(...), $this->comptes->receivedBy($user->id)),
        ];
    }

    private function fromTeam(ReceivedMemberInvitationData $invitation): ReceivedInvitationData
    {
        return new ReceivedInvitationData(
            id: $invitation->id,
            kind: ReceivedInvitationKind::Team,
            organizationName: $invitation->organizationName,
            inviterName: $invitation->inviterName,
            role: $invitation->role->value,
            scopeLabel: $invitation->scopeLabel,
            message: $invitation->message,
            expiresAt: $invitation->expiresAt,
            expired: $invitation->expired,
            requiresTwoFactor: $invitation->requiresTwoFactor,
        );
    }

    private function fromAccount(AccountInvitationData $invitation): ReceivedInvitationData
    {
        return new ReceivedInvitationData(
            id: $invitation->id,
            kind: $invitation->kind === AccountInvitationKind::Owner ? ReceivedInvitationKind::Owner : ReceivedInvitationKind::Tenant,
            organizationName: $invitation->organizationName,
            inviterName: $invitation->inviterName,
            role: $invitation->role,
            scopeLabel: $invitation->kind === AccountInvitationKind::Owner ? 'Les biens de votre mandat' : 'Votre dossier de location',
            message: null,
            expiresAt: $invitation->expiresAt,
            expired: $invitation->expired,
            requiresTwoFactor: false,
        );
    }
}
