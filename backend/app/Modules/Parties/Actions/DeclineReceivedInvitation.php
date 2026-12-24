<?php

declare(strict_types=1);

namespace App\Modules\Parties\Actions;

use App\Modules\Identity\Enums\AccountInvitationKind;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\PublicApi\AccountInvitations;
use App\Modules\Organizations\PublicApi\MemberInvitations;
use App\Modules\Parties\Enums\ErrorCode;
use App\Modules\Parties\Enums\ReceivedInvitationKind;

final readonly class DeclineReceivedInvitation
{
    public function __construct(
        private ResolveReceivedInvitation $resoudre,
        private MemberInvitations $equipe,
        private AccountInvitations $comptes,
    ) {}

    public function handle(User $user, string $id): void
    {
        $invitation = $this->resoudre->handle($user, $id);

        if ($invitation->expired) {
            throw ErrorCode::ReceivedInvitationExpired->problem();
        }

        match ($invitation->kind) {
            ReceivedInvitationKind::Team => $this->equipe->decline($user, $id),
            ReceivedInvitationKind::Tenant => $this->comptes->decline($user->id, AccountInvitationKind::Tenant, $id),
            ReceivedInvitationKind::Owner => $this->comptes->decline($user->id, AccountInvitationKind::Owner, $id),
        };
    }
}
