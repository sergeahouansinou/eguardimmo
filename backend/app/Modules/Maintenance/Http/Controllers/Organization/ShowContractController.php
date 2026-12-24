<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Resources\SupplierContractResource;
use App\Modules\Maintenance\Queries\SupplierContracts;

final class ShowContractController
{
    public function __invoke(string $contract, SupplierContracts $contrats): SupplierContractResource
    {
        $contrat = $contrats->get($contract);

        return new SupplierContractResource($contrat, $contrats->lookups([$contrat]));
    }
}
