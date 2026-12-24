<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Database\Factories;

use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<HousekeepingTask>
 */
final class HousekeepingTaskFactory extends Factory
{
    protected $model = HousekeepingTask::class;

    /**
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'reference' => 'HK-'.mb_strtoupper(bin2hex(random_bytes(3))),
            'property_id' => (string) fake()->uuid(),
            'cleaning_type' => CleaningType::Departure,
            'priority' => Priority::Normal,
            'status' => TaskStatus::Pending,
            'scheduled_on' => '2026-12-01',
            'created_by_user_id' => (string) fake()->uuid(),
        ];
    }
}
