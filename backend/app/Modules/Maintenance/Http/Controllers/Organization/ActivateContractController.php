<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\ActivateContract;
use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;

final class ActivateContractController
{
    public function __invoke(string $contract, ActivateContract $action, SupplierContracts $contrats): SupplierContractResource
    {
        $contrat = $action->handle($contract);

        return new SupplierContractResource($contrat, $contrats->lookups([$contrat]));
    }
}
