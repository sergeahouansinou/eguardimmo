<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Http\Resources\StatsResource;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Queries\Stats;
use Illuminate\Support\Facades\Gate;

final class ShowStatsController
{
    public function __invoke(Stats $statistiques): StatsResource
    {
        Gate::authorize('viewAny', InventoryItem::class);

        return new StatsResource($statistiques->get());
    }
}
