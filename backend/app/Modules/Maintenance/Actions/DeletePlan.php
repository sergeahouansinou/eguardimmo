<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Actions;

use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class DeletePlan
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * Suppression logique : le plan quitte les listes et la génération, les interventions déjà générées restent.
     */
    public function handle(string $planId): void
    {
        DB::transaction(function () use ($planId): void {
            $plan = MaintenancePlan::query()->whereKey($planId)->lockForUpdate()->first() ?? throw ErrorCode::PlanNotFound->problem();

            $plan->delete();
            $this->audit->handle('maintenance.plan.deleted', subject: $plan, metadata: ['reference' => $plan->reference]);
        });
    }
}
