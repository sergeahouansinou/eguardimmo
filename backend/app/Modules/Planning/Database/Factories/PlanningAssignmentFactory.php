<?php

declare(strict_types=1);

namespace App\Modules\Planning\Database\Factories;

use App\Modules\Planning\Models\PlanningAssignment;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PlanningAssignment>
 */
final class PlanningAssignmentFactory extends Factory
{
    protected $model = PlanningAssignment::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => (string) fake()->uuid(),
            'on_date' => '2026-12-01',
            'assigned_by_user_id' => (string) fake()->uuid(),
        ];
    }
}
