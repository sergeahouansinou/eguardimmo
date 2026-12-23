<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\AccountInvitationKind;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Enums\OwnerInvitationStatus;
use App\Modules\Identity\Enums\OwnerRevoker;
use App\Modules\Identity\Enums\TenantInvitationStatus;
use App\Modules\Identity\Enums\TenantRevoker;
use App\Modules\Identity\Models\OwnerInvitation;
use App\Modules\Identity\Models\TenantInvitation;
use App\Modules\Identity\Queries\ReceivedInvitations;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

/**
 * Le refus est une révocation par le compte : l'organisation peut réinviter la même partie ou le même mandant.
 */
final readonly class DeclineAccountInvitation
{
    public function __construct(
        private ReceivedInvitations $recues,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
    ) {}

    public function handle(AccountInvitationKind $kind, string $userId, string $id): void
    {
        match ($kind) {
            AccountInvitationKind::Tenant => $this->tenant($userId, $id),
            AccountInvitationKind::Owner => $this->owner($userId, $id),
        };
    }

    private function tenant(string $userId, string $id): void
    {
        $invitation = $this->recues->tenant($id, $this->email($userId)) ?? throw ErrorCode::TenantInvitationInvalid->problem();

        $this->contexte->run($invitation->organization_id, fn () => DB::transaction(function () use ($invitation, $userId): void {
            $verrouillee = TenantInvitation::query()->whereKey($invitation->id)->lockForUpdate()->first();

            if ($verrouillee === null || $verrouillee->status !== TenantInvitationStatus::Pending || $verrouillee->expires_at->isPast()) {
                throw ErrorCode::TenantInvitationInvalid->problem();
            }

            $verrouillee->forceFill([
                'status' => TenantInvitationStatus::Revoked,
                'token_hash' => null,
                'revoked_at' => now(),
                'revoked_by' => TenantRevoker::Account,
                'revoked_by_user_id' => $userId,
            ])->save();

            $this->audit->handle('identity.tenant_invitation.revoked', $userId, ['party_id' => $verrouillee->party_id, 'by' => TenantRevoker::Account->value, 'declined' => true], $verrouillee);
        }));
    }

    private function owner(string $userId, string $id): void
    {
        $invitation = $this->recues->owner($id, $this->email($userId)) ?? throw ErrorCode::OwnerInvitationInvalid->problem();

        $this->contexte->run($invitation->organization_id, fn () => DB::transaction(function () use ($invitation, $userId): void {
            $verrouillee = OwnerInvitation::query()->whereKey($invitation->id)->lockForUpdate()->first();

            if ($verrouillee === null || $verrouillee->status !== OwnerInvitationStatus::Pending || $verrouillee->expires_at->isPast()) {
                throw ErrorCode::OwnerInvitationInvalid->problem();
            }

            $verrouillee->forceFill([
                ...$verrouillee->endedAttributes(OwnerInvitationStatus::Revoked),
                'revoked_at' => now(),
                'revoked_by' => OwnerRevoker::Account,
                'revoked_by_user_id' => $userId,
            ])->save();

            $this->audit->handle('identity.owner_invitation.revoked', $userId, ['mandant_party_id' => $verrouillee->mandant_party_id, 'by' => OwnerRevoker::Account->value, 'declined' => true], $verrouillee);
        }));
    }

    private function email(string $userId): string
    {
        return $this->recues->verifiedEmail($userId) ?? throw ErrorCode::EmailUnverified->problem();
    }
}
