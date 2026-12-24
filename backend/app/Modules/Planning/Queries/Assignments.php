<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Planning\Data\AssignmentViewData;
use App\Modules\Planning\Data\PersonData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Support\PeopleNames;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

final readonly class Assignments
{
    public const int MAX_DAYS = 62;

    public const int MAX_ROWS = 500;

    public function __construct(private PeopleNames $noms, private Services $services) {}

    public function get(string $id): PlanningAssignment
    {
        return (Str::isUuid($id) ? PlanningAssignment::query()->find($id) : null) ?? throw ErrorCode::AssignmentNotFound->problem();
    }

    public function view(PlanningAssignment $affectation): AssignmentViewData
    {
        return $this->views([$affectation])[0];
    }

    /**
     * Période semi-ouverte [from, to), 62 jours et 500 affectations au plus.
     *
     * @return list<AssignmentViewData>
     */
    public function window(CarbonImmutable $from, CarbonImmutable $to, ?string $collaborateur, ?string $serviceId): array
    {
        $to->diffInDays($from, true) <= self::MAX_DAYS || throw ErrorCode::RangeTooWide->problem();

        $lignes = PlanningAssignment::query()
            ->where('on_date', '>=', $from->toDateString())
            ->where('on_date', '<', $to->toDateString())
            ->when($collaborateur !== null, fn ($q) => $q->where('user_id', $collaborateur))
            ->when($serviceId !== null, fn ($q) => $q->where('service_id', $serviceId))
            ->orderBy('on_date')
            ->orderBy('id')
            ->limit(self::MAX_ROWS + 1)
            ->get()
            ->all();
        $lignes = array_values($lignes);

        count($lignes) <= self::MAX_ROWS || throw ErrorCode::RangeTooWide->problem();

        $vues = $this->views($lignes);
        usort($vues, fn (AssignmentViewData $a, AssignmentViewData $b): int => [$a->onDate, $a->service->startTime, $a->id] <=> [$b->onDate, $b->service->startTime, $b->id]);

        return $vues;
    }

    /**
     * @param  list<PlanningAssignment>  $affectations
     * @return list<AssignmentViewData>
     */
    public function views(array $affectations): array
    {
        $membres = $this->noms->members();
        $ids = array_values(array_unique(array_map(fn (PlanningAssignment $a): string => $a->service_id, $affectations)));
        $services = $ids === [] ? [] : PlanningService::query()->whereIn('id', $ids)->get()->all();
        $services = array_values($services);
        $vues = [];

        foreach ($this->services->views($services) as $vue) {
            $vues[$vue->id] = $vue;
        }

        $existantes = array_values(array_filter($affectations, fn (PlanningAssignment $a): bool => isset($vues[$a->service_id])));

        return array_map(fn (PlanningAssignment $a): AssignmentViewData => new AssignmentViewData(
            $a->id,
            $a->on_date,
            $a->notes,
            PersonData::of($a->user_id, $membres),
            PersonData::of($a->assigned_by_user_id, $membres),
            $vues[$a->service_id],
            $a->created_at,
        ), $existantes);
    }
}
