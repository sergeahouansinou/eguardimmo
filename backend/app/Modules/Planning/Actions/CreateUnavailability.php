<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Data\NewUnavailabilityData;
use App\Modules\Planning\Models\PlanningUnavailability;
use App\Modules\Planning\Support\Assignees;

final readonly class CreateUnavailability
{
    public function __construct(private Assignees $collaborateurs) {}

    public function handle(string $userId, NewUnavailabilityData $donnees): PlanningUnavailability
    {
        $this->collaborateurs->assertActive($donnees->userId);

        return PlanningUnavailability::query()->create([
            'user_id' => $donnees->userId,
            'type' => $donnees->type,
            'start_on' => $donnees->startOn,
            'end_on' => $donnees->endOn,
            'reason' => $donnees->reason,
            'created_by_user_id' => $userId,
        ]);
    }
}
