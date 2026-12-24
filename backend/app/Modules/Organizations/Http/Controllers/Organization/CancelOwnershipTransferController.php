<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\CancelOwnershipTransfer;
use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use Illuminate\Http\Request;

final class CancelOwnershipTransferController
{
    public function __invoke(Request $request, CancelOwnershipTransfer $annuler, OwnershipTransfers $transferts): OwnershipTransferResource
    {
        $transfert = $annuler->handle((string) $request->user()?->getAuthIdentifier());

        return new OwnershipTransferResource($transferts->data([$transfert])[0]);
    }
}
