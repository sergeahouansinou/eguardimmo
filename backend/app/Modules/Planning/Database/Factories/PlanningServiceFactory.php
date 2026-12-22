<?php

declare(strict_types=1);

namespace App\Modules\Planning\Database\Factories;

use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Enums\ServiceType;
use App\Modules\Planning\Models\PlanningService;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PlanningService>
 */
final class PlanningServiceFactory extends Factory
{
    protected $model = PlanningService::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'number' => fake()->unique()->numberBetween(1, 9999),
            'name' => fake()->sentence(2),
            'type' => ServiceType::Morning,
            'status' => ServiceStatus::Draft,
            'start_time' => '07:00',
            'end_time' => '15:00',
            'color' => ServiceType::Morning->defaultColor(),
            'created_by_user_id' => (string) fake()->uuid(),
        ];
    }
}
