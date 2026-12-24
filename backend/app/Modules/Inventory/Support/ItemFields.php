<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Support;

use App\Modules\Inventory\Actions\RecordMovement;
use App\Modules\Inventory\Enums\ItemCategory;
use Illuminate\Validation\Rule;

/**
 * Règles communes à la création et à la modification d'un article.
 */
final class ItemFields
{
    public const int COUT_MAXIMUM = 1_000_000_000;

    public static function category(): mixed
    {
        return Rule::enum(ItemCategory::class);
    }

    /**
     * @return list<string>
     */
    public static function quantity(): array
    {
        return ['integer', 'min:0', 'max:'.RecordMovement::STOCK_MAXIMUM];
    }

    /**
     * @return array<string, list<mixed>>
     */
    public static function common(bool $withMinimum): array
    {
        return [
            'min_quantity' => ['nullable', ...self::quantity()],
            'max_quantity' => ['nullable', ...self::quantity(), ...($withMinimum ? ['gte:min_quantity'] : [])],
            'unit_cost_minor' => ['nullable', 'integer', 'min:0', 'max:'.self::COUT_MAXIMUM],
            'supplier_id' => ['nullable', 'uuid'],
            'property_id' => ['nullable', 'uuid'],
            'unit_id' => ['nullable', 'uuid'],
            'location' => ['nullable', 'string', 'max:120'],
            'barcode' => ['nullable', 'string', 'max:64'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ];
    }
}
