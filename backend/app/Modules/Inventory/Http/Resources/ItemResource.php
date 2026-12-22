<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Resources;

use App\Modules\Inventory\Data\ItemViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Les montants sont des entiers en unités mineures de `currency`. `low` est vrai sous le stock minimum, article actif ou non.
 *
 * @property ItemViewData $resource
 */
final class ItemResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'id' => $a->id,
            'reference' => $a->reference,
            'name' => $a->name,
            'category' => $a->category->value,
            'unit' => $a->unit,
            'quantity' => $a->quantity,
            'min_quantity' => $a->minQuantity,
            'max_quantity' => $a->maxQuantity,
            'unit_cost_minor' => $a->unitCostMinor,
            'currency' => $a->currency,
            'value_minor' => $a->valueMinor,
            'supplier' => $a->supplier,
            'property' => $a->property,
            'unit_ref' => $a->unitRef,
            'location' => $a->location,
            'barcode' => $a->barcode,
            'notes' => $a->notes,
            'active' => $a->active,
            'low' => $a->low,
            'last_restock_at' => $a->lastRestockAt?->toIso8601String(),
            'created_at' => $a->createdAt->toIso8601String(),
        ];
    }
}
