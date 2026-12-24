<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Database\Factories;

use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Modules\Incidents\Models\Incident;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Incident>
 */
final class IncidentFactory extends Factory
{
    protected $model = Incident::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'unit_id' => (string) fake()->uuid(),
            'zone' => 'Cuisine',
            'element' => 'Plomberie',
            'priority' => IncidentPriority::Medium,
            'status' => IncidentStatus::Pending,
            'description' => fake()->sentence(6),
            'reported_by_user_id' => (string) fake()->uuid(),
            'reported_on' => '2026-12-01',
            'lock_version' => 1,
        ];
    }
}
