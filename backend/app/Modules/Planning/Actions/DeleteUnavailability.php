<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Models\PlanningUnavailability;
use Illuminate\Support\Facades\DB;

final readonly class DeleteUnavailability
{
    public function handle(PlanningUnavailability $indisponibilite): void
    {
        DB::transaction(function () use ($indisponibilite): void {
            $verrouillee = PlanningUnavailability::query()->whereKey($indisponibilite->id)->lockForUpdate()->firstOrFail();

            $verrouillee->approved_at === null || throw ErrorCode::UnavailabilityLocked->problem();

            $verrouillee->delete();
        });
    }
}
