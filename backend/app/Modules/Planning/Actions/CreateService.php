<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Data\NewServiceData;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Support\ServiceNumbers;
use Illuminate\Support\Facades\DB;

final readonly class CreateService
{
    public function __construct(private ServiceNumbers $numeros) {}

    public function handle(string $userId, NewServiceData $donnees): PlanningService
    {
        return DB::transaction(fn (): PlanningService => PlanningService::query()->create([
            'number' => $this->numeros->next(),
            'name' => $donnees->name,
            'type' => $donnees->type,
            'status' => ServiceStatus::Draft,
            'start_time' => $donnees->startTime,
            'end_time' => $donnees->endTime,
            'color' => $donnees->color ?? $donnees->type->defaultColor(),
            'recurrence_days' => $donnees->recurrenceDays === [] ? null : $donnees->recurrenceDays,
            'description' => $donnees->description,
            'created_by_user_id' => $userId,
        ]));
    }
}
