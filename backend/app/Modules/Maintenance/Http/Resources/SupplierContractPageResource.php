<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Models\SupplierContract;
use App\Modules\Maintenance\Queries\ContractLookups;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\ResourceCollection;
use Illuminate\Pagination\CursorPaginator;

/**
 * @property CursorPaginator<int, SupplierContract> $resource
 */
final class SupplierContractPageResource extends ResourceCollection
{
    /**
     * @param  CursorPaginator<int, SupplierContract>  $page
     */
    public function __construct(CursorPaginator $page, private readonly ContractLookups $lookups)
    {
        parent::__construct($page);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_values($this->resource->getCollection()->map(fn (SupplierContract $c): array => (new SupplierContractResource($c, $this->lookups))->toArray($request))->all());
    }
}
