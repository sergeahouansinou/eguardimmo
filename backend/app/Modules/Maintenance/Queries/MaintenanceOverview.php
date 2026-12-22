<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Data\MaintenanceOverviewData;
use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Modules\Maintenance\Enums\InterventionStatus;
use App\Modules\Maintenance\Models\Equipment;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\MaintenancePlan;
use Carbon\CarbonImmutable;

final class MaintenanceOverview
{
    private const int FENETRE_MOYENNE_JOURS = 90;

    public function of(CarbonImmutable $today): MaintenanceOverviewData
    {
        $statuts = Equipment::query()->toBase()->selectRaw('status, COUNT(*) AS total')->groupBy('status')->pluck('total', 'status');
        $compter = fn (EquipmentStatus $statut): int => (int) ($statuts[$statut->value] ?? 0);

        $debutDuMois = $today->startOfMonth();
        $actifs = MaintenancePlan::query()->where('is_active', true)->count();

        return new MaintenanceOverviewData(
            [
                'total' => (int) $statuts->sum(),
                'operational' => $compter(EquipmentStatus::Operational),
                'needs_maintenance' => $compter(EquipmentStatus::NeedsMaintenance),
                'under_repair' => $compter(EquipmentStatus::UnderRepair),
                'out_of_service' => $compter(EquipmentStatus::OutOfService),
            ],
            [
                'active' => $actifs,
                'inactive' => MaintenancePlan::query()->where('is_active', false)->count(),
                'overdue' => MaintenancePlan::query()->where('is_active', true)->where('next_due_on', '<', $today->toDateString())->count(),
            ],
            [
                'this_month' => Intervention::query()->where('reported_on', '>=', $debutDuMois->toDateString())->where('reported_on', '<', $debutDuMois->addMonth()->toDateString())->count(),
                'average_days' => $this->averageDays($today),
            ],
        );
    }

    private function averageDays(CarbonImmutable $today): ?float
    {
        $lignes = Intervention::query()
            ->whereIn('status', [InterventionStatus::Completed->value, InterventionStatus::Invoiced->value, InterventionStatus::Closed->value])
            ->where('completed_on', '>=', $today->subDays(self::FENETRE_MOYENNE_JOURS)->toDateString())
            ->where('completed_on', '<', $today->addDay()->toDateString())
            ->toBase()->selectRaw('reported_on, completed_on, COUNT(*) AS total')->groupBy('reported_on', 'completed_on')->get();

        $interventions = 0;
        $jours = 0;

        foreach ($lignes as $ligne) {
            $total = (int) $ligne->total;
            $interventions += $total;
            $jours += $total * (int) CarbonImmutable::parse(substr((string) $ligne->reported_on, 0, 10))->diffInDays(CarbonImmutable::parse(substr((string) $ligne->completed_on, 0, 10)), true);
        }

        return $interventions === 0 ? null : round($jours / $interventions, 1);
    }
}
