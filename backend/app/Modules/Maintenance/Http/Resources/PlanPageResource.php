<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Resources;

use App\Modules\Maintenance\Data\PlanLookups;
use App\Modules\Maintenance\Models\MaintenancePlan;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\ResourceCollection;
use Illuminate\Pagination\CursorPaginator;

/**
 * @property CursorPaginator<int, MaintenancePlan> $resource
 */
final class PlanPageResource extends ResourceCollection
{
    /**
     * @param  CursorPaginator<int, MaintenancePlan>  $page
     */
    public function __construct(CursorPaginator $page, private readonly PlanLookups $noms, private readonly CarbonImmutable $today)
    {
        parent::__construct($page);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_values($this->resource->getCollection()->map(fn (MaintenancePlan $p): array => (new PlanResource($p, $this->noms, $this->today))->toArray($request))->all());
    }
}
