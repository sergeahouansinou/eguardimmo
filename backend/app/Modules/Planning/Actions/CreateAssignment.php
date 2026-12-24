<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Data\NewAssignmentData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Models\PlanningUnavailability;
use App\Modules\Planning\Support\Assignees;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

final readonly class CreateAssignment
{
    public function __construct(private Assignees $collaborateurs) {}

    /**
     * Le service est verrouillé le temps du contrôle de doublon : deux affectations identiques ne passent pas ensemble.
     */
    public function handle(string $userId, NewAssignmentData $donnees): PlanningAssignment
    {
        $this->collaborateurs->assertActive($donnees->userId);

        return DB::transaction(function () use ($userId, $donnees): PlanningAssignment {
            $service = (Str::isUuid($donnees->serviceId) ? PlanningService::query()->whereKey($donnees->serviceId)->lockForUpdate()->first() : null)
                ?? throw ErrorCode::ServiceNotFound->problem();

            $service->status === ServiceStatus::Published || throw ErrorCode::ServiceNotPublished->problem();

            PlanningAssignment::query()->where('service_id', $service->id)->where('user_id', $donnees->userId)->whereDate('on_date', $donnees->onDate)->exists()
                && throw ErrorCode::AssignmentDuplicate->problem();

            PlanningUnavailability::query()->where('user_id', $donnees->userId)->whereNotNull('approved_at')
                ->whereDate('start_on', '<=', $donnees->onDate)->whereDate('end_on', '>=', $donnees->onDate)->exists()
                && throw ErrorCode::CollaboratorUnavailable->problem();

            return PlanningAssignment::query()->create([
                'service_id' => $service->id,
                'user_id' => $donnees->userId,
                'on_date' => $donnees->onDate,
                'notes' => $donnees->notes,
                'assigned_by_user_id' => $userId,
            ]);
        });
    }
}
