<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Database\Factories;

use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryMovement;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<InventoryMovement>
 */
final class InventoryMovementFactory extends Factory
{
    protected $model = InventoryMovement::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'kind' => MovementKind::In,
            'quantity' => 1,
            'quantity_before' => 0,
            'quantity_after' => 1,
            'actor_user_id' => (string) fake()->uuid(),
        ];
    }
}
