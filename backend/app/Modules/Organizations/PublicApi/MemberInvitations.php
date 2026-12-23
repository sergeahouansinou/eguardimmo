<?php

declare(strict_types=1);

namespace App\Modules\Organizations\PublicApi;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Actions\AcceptReceivedInvitation;
use App\Modules\Organizations\Actions\DeclineReceivedInvitation;
use App\Modules\Organizations\Data\MembershipJoinedData;
use App\Modules\Organizations\Data\ReceivedMemberInvitationData;
use App\Modules\Organizations\Queries\ReceivedMemberInvitations;

/**
 * Invitations d'équipe reçues par un compte, désignées par leur identifiant (le jeton n'est pas relisible). Seule l'adresse
 * confirmée du compte ouvre l'accès : toute autre invitation se comporte comme inexistante.
 */
final readonly class MemberInvitations
{
    public function __construct(
        private ReceivedMemberInvitations $recues,
        private AcceptReceivedInvitation $accepter,
        private DeclineReceivedInvitation $refuser,
    ) {}

    /**
     * Invitations en attente, et celles échues depuis moins de trente jours. Vide si l'adresse n'est pas confirmée.
     *
     * @return list<ReceivedMemberInvitationData>
     */
    public function receivedBy(User $user): array
    {
        return $user->email_verified_at === null ? [] : $this->recues->forEmail($user->email);
    }

    public function find(User $user, string $id): ?ReceivedMemberInvitationData
    {
        $membre = $user->email_verified_at === null ? null : $this->recues->one($id, $user->email);

        return $membre === null ? null : $this->recues->data($membre);
    }

    public function accept(User $user, string $id): MembershipJoinedData
    {
        $membre = $this->accepter->handle($user, $id);

        return new MembershipJoinedData($membre->organization_id, $membre->role);
    }

    public function decline(User $user, string $id): void
    {
        $this->refuser->handle($user, $id);
    }
}
