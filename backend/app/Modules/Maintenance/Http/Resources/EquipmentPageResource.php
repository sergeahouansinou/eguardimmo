<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Data\EquipmentLookups;
use App\Modules\Maintenance\Models\Equipment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\ResourceCollection;
use Illuminate\Pagination\CursorPaginator;

/**
 * @property CursorPaginator<int, Equipment> $resource
 */
final class EquipmentPageResource extends ResourceCollection
{
    /**
     * @param  CursorPaginator<int, Equipment>  $page
     */
    public function __construct(CursorPaginator $page, private readonly EquipmentLookups $noms)
    {
        parent::__construct($page);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_values($this->resource->getCollection()->map(fn (Equipment $e): array => (new EquipmentResource($e, $this->noms))->toArray($request))->all());
    }
}
