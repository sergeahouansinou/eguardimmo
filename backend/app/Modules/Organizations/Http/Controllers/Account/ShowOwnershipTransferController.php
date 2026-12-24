<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Account;

use App\Modules\Organizations\Enums\ErrorCode;
use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use Illuminate\Http\Request;

final class ShowOwnershipTransferController
{
    public function __invoke(Request $request, string $transfer, OwnershipTransfers $transferts): OwnershipTransferResource
    {
        $trouve = $transferts->forParticipant((string) $request->user()?->getAuthIdentifier(), $transfer) ?? throw ErrorCode::OwnershipTransferNotFound->problem();

        return new OwnershipTransferResource($transferts->data([$trouve])[0]);
    }
}
