<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Controllers\Organization;

use App\Modules\Organizations\Actions\InitiateOwnershipTransfer;
use App\Modules\Organizations\Http\Requests\InitiateOwnershipTransferRequest;
use App\Modules\Organizations\Http\Resources\OwnershipTransferResource;
use App\Modules\Organizations\Queries\OwnershipTransfers;
use App\Modules\Organizations\Support\OrganizationContext;
use Illuminate\Http\JsonResponse;

final class InitiateOwnershipTransferController
{
    public function __invoke(InitiateOwnershipTransferRequest $request, InitiateOwnershipTransfer $lancer, OwnershipTransfers $transferts): JsonResponse
    {
        $transfert = $lancer->handle(
            OrganizationContext::organization($request),
            OrganizationContext::member($request),
            (string) $request->string('member_id'),
            $request->reason(),
        );

        return (new OwnershipTransferResource($transferts->data([$transfert])[0]))->response()->setStatusCode(201);
    }
}
