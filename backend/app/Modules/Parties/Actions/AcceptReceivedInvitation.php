<?php

declare(strict_types=1);

namespace App\Modules\Parties\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\PublicApi\MemberInvitations;
use App\Modules\Parties\Data\ReceivedInvitationAcceptedData;
use App\Modules\Parties\Enums\ErrorCode;
use App\Modules\Parties\Enums\ReceivedInvitationKind;
use Illuminate\Validation\ValidationException;

final readonly class AcceptReceivedInvitation
{
    public function __construct(
        private ResolveReceivedInvitation $resoudre,
        private MemberInvitations $equipe,
        private AcceptTenantInvitation $locataires,
        private AcceptOwnerInvitation $proprietaires,
    ) {}

    public function handle(User $user, string $id, bool $consent, #[\SensitiveParameter] ?string $code): ReceivedInvitationAcceptedData
    {
        $invitation = $this->resoudre->handle($user, $id);

        if ($invitation->expired) {
            throw ErrorCode::ReceivedInvitationExpired->problem();
        }

        return match ($invitation->kind) {
            ReceivedInvitationKind::Team => $this->team($user, $id),
            ReceivedInvitationKind::Tenant => $this->tenant($user, $id, $consent),
            ReceivedInvitationKind::Owner => $this->owner($user, $id, $consent, $code),
        };
    }

    private function team(User $user, string $id): ReceivedInvitationAcceptedData
    {
        $adhesion = $this->equipe->accept($user, $id);

        return new ReceivedInvitationAcceptedData(ReceivedInvitationKind::Team, $adhesion->organizationId, $adhesion->role->value);
    }

    private function tenant(User $user, string $id, bool $consent): ReceivedInvitationAcceptedData
    {
        $lien = $this->locataires->handleById($user->id, $id, $consent);

        return new ReceivedInvitationAcceptedData(ReceivedInvitationKind::Tenant, $lien->organizationId, null);
    }

    private function owner(User $user, string $id, bool $consent, #[\SensitiveParameter] ?string $code): ReceivedInvitationAcceptedData
    {
        if ($code === null || $code === '') {
            throw ValidationException::withMessages(['code' => ['Saisissez le code d\'appariement remis par votre agence.']]);
        }

        $lien = $this->proprietaires->handleById($user->id, $id, $code, $consent);

        return new ReceivedInvitationAcceptedData(ReceivedInvitationKind::Owner, $lien->organizationId, $lien->role->value);
    }
}
