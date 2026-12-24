<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Http\Requests\ListContractsRequest;
use App\Modules\Maintenance\Http\Resources\SupplierContractPageResource;
use App\Modules\Maintenance\Queries\SupplierContracts;

final class ListContractsController
{
    public function __invoke(ListContractsRequest $request, SupplierContracts $contrats): SupplierContractPageResource
    {
        $page = $contrats->page($request->toFilters());

        return new SupplierContractPageResource($page, $contrats->lookups($page->getCollection()));
    }
}
