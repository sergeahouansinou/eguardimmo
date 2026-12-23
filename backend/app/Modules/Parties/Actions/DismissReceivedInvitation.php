<?php

declare(strict_types=1);

namespace App\Modules\Parties\Actions;

use App\Modules\Identity\Models\User;
use App\Modules\Parties\Enums\ErrorCode;
use App\Modules\Parties\Models\InvitationDismissal;
use App\Shared\Audit\RecordAudit;
use Illuminate\Database\UniqueConstraintViolationException;

/**
 * Masque une invitation expirée de la liste du compte, sans toucher à l'invitation. Rejouable : un second appel ne change rien.
 */
final readonly class DismissReceivedInvitation
{
    public function __construct(
        private ResolveReceivedInvitation $resoudre,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, string $id): void
    {
        $invitation = $this->resoudre->handle($user, $id);

        if (! $invitation->expired) {
            throw ErrorCode::ReceivedInvitationNotExpired->problem();
        }

        try {
            $masquage = InvitationDismissal::query()->firstOrCreate(
                ['user_id' => $user->id, 'invitation_id' => $id],
                ['kind' => $invitation->kind->value, 'dismissed_at' => now()],
            );
        } catch (UniqueConstraintViolationException) {
            return;
        }

        if ($masquage->wasRecentlyCreated) {
            $this->audit->handle('parties.received_invitation.dismissed', $user->id, ['invitation_id' => $id, 'kind' => $invitation->kind->value]);
        }
    }
}
