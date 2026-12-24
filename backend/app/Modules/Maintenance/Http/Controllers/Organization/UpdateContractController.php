<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\UpdateContract;
use App\Modules\Maintenance\Http\Requests\UpdateContractRequest;
use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;

final class UpdateContractController
{
    public function __invoke(string $contract, UpdateContractRequest $request, UpdateContract $action, SupplierContracts $contrats): SupplierContractResource
    {
        $contrat = $action->handle($contract, $request->toData(), $request->lockVersion());

        return new SupplierContractResource($contrat, $contrats->lookups([$contrat]));
    }
}
