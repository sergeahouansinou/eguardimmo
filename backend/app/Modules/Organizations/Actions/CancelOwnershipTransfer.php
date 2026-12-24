<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Actions;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Modules\Organizations\Models\OrganizationOwnershipTransfer;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use Illuminate\Support\Facades\DB;

final readonly class CancelOwnershipTransfer
{
    public function __construct(private OwnershipTransfers $transferts, private CloseOwnershipTransfer $cloture) {}

    public function handle(string $titulaireUserId): OrganizationOwnershipTransfer
    {
        return DB::transaction(function () use ($titulaireUserId): OrganizationOwnershipTransfer {
            $transfert = $this->transferts->pending(lock: true);

            if ($transfert === null || ! $transfert->isOpen()) {
                throw ErrorCode::OwnershipTransferNotFound->problem();
            }

            $this->cloture->handle($transfert, OwnershipTransferStatus::Cancelled, $titulaireUserId);

            return $transfert;
        });
    }
}
