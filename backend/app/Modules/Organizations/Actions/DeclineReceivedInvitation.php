<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Queries\ReceivedMemberInvitations;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

/**
 * Même effet que le retrait d'un membre invité : la ligne est archivée, jeton effacé, et l'organisation peut réinviter l'adresse.
 */
final readonly class DeclineReceivedInvitation
{
    public function __construct(
        private ReceivedMemberInvitations $recues,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, string $id): void
    {
        $invitation = $user->email_verified_at === null ? null : $this->recues->one($id, $user->email);

        if ($invitation === null || $invitation->invitation_expires_at === null || $invitation->invitation_expires_at->isPast()) {
            throw ErrorCode::InvitationInvalid->problem();
        }

        $this->contexte->run($invitation->organization_id, fn () => DB::transaction(function () use ($invitation, $user): void {
            $membre = OrganizationMember::query()->whereKey($invitation->id)->lockForUpdate()->first();

            if ($membre === null || $membre->status !== MemberStatus::Invited || $membre->invitation_expires_at === null || $membre->invitation_expires_at->isPast()) {
                throw ErrorCode::InvitationInvalid->problem();
            }

            $membre->forceFill(['invitation_token_hash' => null, 'invitation_expires_at' => null])->save();
            $membre->delete();
            $this->audit->handle('organizations.invitation.declined', $user->id, ['member_id' => $membre->id, 'role' => $membre->role->value], $membre);
        }));
    }
}
