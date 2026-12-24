<?php

declare(strict_types=1);

namespace App\Modules\Inventory;

use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Models\InventoryMovement;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Support\ServiceProvider;

final class InventoryServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        Relation::enforceMorphMap([
            'inventory_item' => InventoryItem::class,
            'inventory_movement' => InventoryMovement::class,
        ]);
    }
}
