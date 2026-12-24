<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Database\Factories;

use App\Modules\Inventory\Enums\ItemCategory;
use App\Modules\Inventory\Models\InventoryItem;
use Illuminate\Database\Eloquent\Factories\Factory;
use Money\Currency;
use Money\Money;

/**
 * @extends Factory<InventoryItem>
 */
final class InventoryItemFactory extends Factory
{
    protected $model = InventoryItem::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'reference' => 'ART-'.fake()->unique()->numerify('######'),
            'name' => fake()->words(2, true),
            'category' => ItemCategory::Cleaning,
            'unit' => 'pièce',
            'quantity' => 10,
            'min_quantity' => 2,
            'unit_cost_minor' => new Money(1500, new Currency('EUR')),
            'created_by_user_id' => (string) fake()->uuid(),
        ];
    }
}
