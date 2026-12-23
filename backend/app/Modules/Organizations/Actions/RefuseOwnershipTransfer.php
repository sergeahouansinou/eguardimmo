<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

final readonly class RefuseOwnershipTransfer
{
    public function __construct(
        private OwnershipTransfers $transferts,
        private ExpireOwnershipTransfers $expiration,
        private CloseOwnershipTransfer $cloture,
        private CurrentOrganization $contexte,
    ) {}

    public function handle(string $userId, string $id, ?string $motif): OrganizationOwnershipTransfer
    {
        $transfert = $this->transferts->forRecipient($userId, $id) ?? throw ErrorCode::OwnershipTransferNotFound->problem();

        if ($transfert->status === OwnershipTransferStatus::Pending && $transfert->expires_at->isPast()) {
            $this->expiration->expire($transfert);
            throw ErrorCode::OwnershipTransferExpired->problem();
        }

        return $this->contexte->run($transfert->organization_id, fn (): OrganizationOwnershipTransfer => DB::transaction(function () use ($transfert, $userId, $motif): OrganizationOwnershipTransfer {
            $verrouille = OrganizationOwnershipTransfer::query()->whereKey($transfert->id)->lockForUpdate()->firstOrFail();

            if ($verrouille->status === OwnershipTransferStatus::Refused) {
                return $verrouille;
            }

            if ($verrouille->status !== OwnershipTransferStatus::Pending) {
                throw ErrorCode::OwnershipTransferNotPending->problem();
            }

            if ($verrouille->expires_at->isPast()) {
                throw ErrorCode::OwnershipTransferExpired->problem();
            }

            $this->cloture->handle($verrouille, OwnershipTransferStatus::Refused, $userId, $motif);

            return $verrouille;
        }));
    }
}
