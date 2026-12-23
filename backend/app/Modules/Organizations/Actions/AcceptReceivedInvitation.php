<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Models\Organization;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Queries\ReceivedMemberInvitations;
use App\Shared\Audit\RecordAudit;

final readonly class AcceptReceivedInvitation
{
    public function __construct(
        private ReceivedMemberInvitations $recues,
        private AcceptInvitation $adhesion,
        private RecordAudit $audit,
    ) {}

    /**
     * Même filtre que la liste : l'adresse confirmée du compte. Une invitation d'une autre adresse, inconnue, expirée ou déjà
     * traitée répond la même erreur. L'organisation qui exige la double authentification ne reçoit pas un membre qu'elle
     * refuserait ensuite à l'entrée.
     */
    public function handle(User $user, string $id): OrganizationMember
    {
        $invitation = $user->email_verified_at === null ? null : $this->recues->one($id, $user->email);

        if ($invitation === null || $invitation->invitation_expires_at === null || $invitation->invitation_expires_at->isPast()) {
            throw ErrorCode::InvitationInvalid->problem();
        }

        $organisation = Organization::query()->find($invitation->organization_id);

        if ($organisation !== null && $organisation->two_factor_required && ! $user->hasConfirmedTwoFactor()) {
            throw ErrorCode::TwoFactorRequired->problem();
        }

        $membre = $this->adhesion->join($user, $invitation);
        $this->audit->handle('organizations.invitation.accepted', $user->id, ['member_id' => $membre->id, 'role' => $membre->role->value], $membre);

        return $membre;
    }
}
