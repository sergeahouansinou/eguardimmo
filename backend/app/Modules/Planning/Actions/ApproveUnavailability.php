<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Models\PlanningUnavailability;
use Illuminate\Support\Facades\DB;

final readonly class ApproveUnavailability
{
    public function handle(PlanningUnavailability $indisponibilite, string $userId): PlanningUnavailability
    {
        return DB::transaction(function () use ($indisponibilite, $userId): PlanningUnavailability {
            $verrouillee = PlanningUnavailability::query()->whereKey($indisponibilite->id)->lockForUpdate()->firstOrFail();

            $verrouillee->approved_at === null || throw ErrorCode::UnavailabilityApproved->problem();

            $verrouillee->forceFill(['approved_at' => now(), 'approved_by_user_id' => $userId])->save();

            return $verrouillee;
        });
    }
}
