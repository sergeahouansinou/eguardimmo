<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Account;

use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListOwnershipTransfersController
{
    public function __invoke(Request $request, OwnershipTransfers $transferts): AnonymousResourceCollection
    {
        $liste = $transferts->listForParticipant((string) $request->user()?->getAuthIdentifier());

        return OwnershipTransferResource::collection($transferts->data($liste));
    }
}
