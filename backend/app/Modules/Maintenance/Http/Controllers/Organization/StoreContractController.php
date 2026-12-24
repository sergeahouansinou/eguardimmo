<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\CreateContract;
use App\Modules\Maintenance\Http\Requests\StoreContractRequest;
use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;
use Illuminate\Http\JsonResponse;

final class StoreContractController
{
    public function __invoke(StoreContractRequest $request, CreateContract $action, SupplierContracts $contrats): JsonResponse
    {
        $contrat = $action->handle($request->supplierProfileId(), $request->toData(), $request->renewsContractId());

        return (new SupplierContractResource($contrat, $contrats->lookups([$contrat])))->response()->setStatusCode(201);
    }
}
