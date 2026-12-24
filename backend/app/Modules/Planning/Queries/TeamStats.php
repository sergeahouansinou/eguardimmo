<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Planning\Data\TeamStatsData;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Models\PlanningUnavailability;
use App\Modules\Planning\Support\PeopleNames;

final readonly class TeamStats
{
    public function __construct(private PeopleNames $noms) {}

    /**
     * Période semi-ouverte [from, to) pour les affectations « de la période ».
     */
    public function get(string $from, string $to): TeamStatsData
    {
        $services = PlanningService::query()->toBase()->selectRaw(
            'COUNT(*) AS total, '
            .'SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS published, '
            .'SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS draft, '
            .'SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS archived',
            [ServiceStatus::Published->value, ServiceStatus::Draft->value, ServiceStatus::Archived->value],
        )->first();
        $affectations = PlanningAssignment::query()->toBase()->selectRaw(
            'COUNT(*) AS total, SUM(CASE WHEN on_date >= ? AND on_date < ? THEN 1 ELSE 0 END) AS in_range',
            [$from, $to],
        )->first();
        $indisponibilites = PlanningUnavailability::query()->toBase()->selectRaw(
            'COUNT(*) AS total, SUM(CASE WHEN approved_at IS NULL THEN 1 ELSE 0 END) AS pending',
        )->first();

        return new TeamStatsData(
            (int) ($services->total ?? 0),
            (int) ($services->published ?? 0),
            (int) ($services->draft ?? 0),
            (int) ($services->archived ?? 0),
            (int) ($affectations->total ?? 0),
            (int) ($affectations->in_range ?? 0),
            count($this->noms->members()),
            (int) ($indisponibilites->total ?? 0),
            (int) ($indisponibilites->pending ?? 0),
        );
    }
}
