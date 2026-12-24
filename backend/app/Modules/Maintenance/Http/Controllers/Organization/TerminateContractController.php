<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\TerminateContract;
use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;

final class TerminateContractController
{
    public function __invoke(string $contract, TerminateContract $action, SupplierContracts $contrats): SupplierContractResource
    {
        $contrat = $action->handle($contract);

        return new SupplierContractResource($contrat, $contrats->lookups([$contrat]));
    }
}
