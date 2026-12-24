<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;

final readonly class ExpireOwnershipTransfers
{
    public function __construct(
        private OwnershipTransfers $transferts,
        private CloseOwnershipTransfer $cloture,
        private CurrentOrganization $contexte,
    ) {}

    public function handle(int $limite = 500): int
    {
        $traites = 0;

        foreach ($this->transferts->overdue($limite) as $transfert) {
            $traites += $this->expire($transfert) ? 1 : 0;
        }

        return $traites;
    }

    public function expire(OrganizationOwnershipTransfer $transfert): bool
    {
        return $this->contexte->run($transfert->organization_id, fn (): bool => DB::transaction(function () use ($transfert): bool {
            $verrouille = OrganizationOwnershipTransfer::query()->whereKey($transfert->id)->lockForUpdate()->first();

            if ($verrouille === null || $verrouille->status !== OwnershipTransferStatus::Pending || ! $verrouille->expires_at->isPast()) {
                return false;
            }

            $this->cloture->handle($verrouille, OwnershipTransferStatus::Expired, null);

            return true;
        }));
    }
}
