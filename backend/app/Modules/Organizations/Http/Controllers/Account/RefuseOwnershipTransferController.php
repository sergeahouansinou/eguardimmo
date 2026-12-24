<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Account;

use App\Modules\Organizations\Actions\RefuseOwnershipTransfer;
use App\Modules\Organizations\Http\Requests\RefuseOwnershipTransferRequest;
use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;

final class RefuseOwnershipTransferController
{
    public function __invoke(RefuseOwnershipTransferRequest $request, string $transfer, RefuseOwnershipTransfer $refuser, OwnershipTransfers $transferts): OwnershipTransferResource
    {
        $refuse = $refuser->handle((string) $request->user()?->getAuthIdentifier(), $transfer, $request->reason());

        return new OwnershipTransferResource($transferts->data([$refuse])[0]);
    }
}
