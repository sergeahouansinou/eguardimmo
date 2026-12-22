<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Models\PlanningService;
use Illuminate\Support\Facades\DB;

final readonly class ChangeServiceStatus
{
    /**
     * Publier suppose un brouillon, archiver un service publié.
     */
    public function handle(PlanningService $service, ServiceStatus $cible): PlanningService
    {
        return DB::transaction(function () use ($service, $cible): PlanningService {
            $verrouille = PlanningService::query()->whereKey($service->id)->lockForUpdate()->firstOrFail();

            match ($cible) {
                ServiceStatus::Published => $verrouille->status === ServiceStatus::Draft || throw ErrorCode::ServiceNotDraft->problem(),
                ServiceStatus::Archived => $verrouille->status === ServiceStatus::Published || throw ErrorCode::ServiceNotPublished->problem(),
                ServiceStatus::Draft => throw ErrorCode::ServiceNotDraft->problem(),
            };

            $verrouille->forceFill([
                'status' => $cible,
                'published_at' => $cible === ServiceStatus::Published ? now() : $verrouille->published_at,
            ])->save();

            return $verrouille;
        });
    }
}
