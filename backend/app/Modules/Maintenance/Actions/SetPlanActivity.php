<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class SetPlanActivity
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Idempotent : un plan déjà dans l'état demandé n'est pas réécrit.
     */
    public function handle(string $planId, bool $active): MaintenancePlan
    {
        return DB::transaction(function () use ($planId, $active): MaintenancePlan {
            $plan = MaintenancePlan::query()->whereKey($planId)->lockForUpdate()->first() ?? throw ErrorCode::PlanNotFound->problem();

            if ($plan->is_active === $active) {
                return $plan;
            }

            $plan->forceFill(['is_active' => $active, 'lock_version' => $plan->lock_version + 1])->save();
            $this->audit->handle($active ? 'maintenance.plan.activated' : 'maintenance.plan.deactivated', subject: $plan, metadata: ['reference' => $plan->reference]);

            return $plan;
        });
    }
}
