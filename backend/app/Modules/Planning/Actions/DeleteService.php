<?php

declare(strict_types=1);

namespace App\Modules\Planning\Actions;

use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use Illuminate\Support\Facades\DB;

final readonly class DeleteService
{
    /**
     * Retire le service et ses affectations du planning ; les lignes restent en base (suppression logique) et les retraits sont audités.
     */
    public function handle(PlanningService $service): void
    {
        DB::transaction(function () use ($service): void {
            $verrouille = PlanningService::query()->whereKey($service->id)->lockForUpdate()->firstOrFail();

            foreach (PlanningAssignment::query()->where('service_id', $verrouille->id)->lockForUpdate()->get() as $affectation) {
                $affectation->delete();
            }

            $verrouille->delete();
        });
    }
}
