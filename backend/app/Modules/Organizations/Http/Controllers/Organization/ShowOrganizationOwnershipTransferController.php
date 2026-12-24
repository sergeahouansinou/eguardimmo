<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use Illuminate\Http\JsonResponse;

final class ShowOrganizationOwnershipTransferController
{
    public function __invoke(OwnershipTransfers $transferts): JsonResponse|OwnershipTransferResource
    {
        $dernier = $transferts->latest();

        if ($dernier === null) {
            return new JsonResponse(['data' => null]);
        }

        return new OwnershipTransferResource($transferts->data([$dernier])[0]);
    }
}
