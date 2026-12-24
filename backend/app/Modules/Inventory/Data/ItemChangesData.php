<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Data;

final readonly class ItemChangesData
{
    /**
     * @param  array<string, mixed>  $fields  colonnes transmises seulement : name, category, unit, min_quantity, max_quantity, unit_cost_minor, supplier_id, property_id, unit_id, location, barcode, notes, active
     */
    public function __construct(public array $fields) {}
}
