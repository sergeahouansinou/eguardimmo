<?php

declare(strict_types=1);

namespace App\Modules\Planning\Database\Factories;

use App\Modules\Planning\Enums\UnavailabilityType;
use App\Modules\Planning\Models\PlanningUnavailability;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<PlanningUnavailability>
 */
final class PlanningUnavailabilityFactory extends Factory
{
    protected $model = PlanningUnavailability::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => (string) fake()->uuid(),
            'type' => UnavailabilityType::Leave,
            'start_on' => '2026-12-01',
            'end_on' => '2026-12-03',
            'created_by_user_id' => (string) fake()->uuid(),
        ];
    }
}
