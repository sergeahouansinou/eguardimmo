<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Resources;

use App\Modules\Inventory\Data\MovementViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * `quantity` est signée (variation du stock) ; `quantity_after` donne le stock obtenu.
 *
 * @property MovementViewData $resource
 */
final class MovementResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $m = $this->resource;

        return [
            'id' => $m->id,
            'item' => $m->item,
            'kind' => $m->kind->value,
            'quantity' => $m->quantity,
            'quantity_before' => $m->quantityBefore,
            'quantity_after' => $m->quantityAfter,
            'reason' => $m->reason,
            'notes' => $m->notes,
            'property' => $m->property,
            'actor' => $m->actor,
            'created_at' => $m->createdAt->toIso8601String(),
        ];
    }
}
