<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Planning\Data\PageInfoData;
use App\Modules\Planning\Data\PersonData;
use App\Modules\Planning\Data\ServiceViewData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use App\Modules\Planning\Support\PeopleNames;
use Illuminate\Support\Str;

final readonly class Services
{
    public function __construct(private PeopleNames $noms) {}

    public function get(string $id): PlanningService
    {
        return (Str::isUuid($id) ? PlanningService::query()->find($id) : null) ?? throw ErrorCode::ServiceNotFound->problem();
    }

    public function view(PlanningService $service): ServiceViewData
    {
        return $this->views([$service])[0];
    }

    /**
     * @return PageInfoData<ServiceViewData>
     */
    public function page(?ServiceStatus $statut, int $parPage): PageInfoData
    {
        $page = PlanningService::query()
            ->when($statut !== null, fn ($q) => $q->where('status', $statut?->value))
            ->orderBy('id')
            ->cursorPaginate($parPage);
        /** @var list<PlanningService> $services */
        $services = array_values($page->items());

        return new PageInfoData($this->views($services), $page->hasMorePages(), $page->nextCursor()?->encode());
    }

    /**
     * @param  list<PlanningService>  $services
     * @return list<ServiceViewData>
     */
    public function views(array $services): array
    {
        $membres = $this->noms->members();
        $comptes = $services === [] ? [] : PlanningAssignment::query()
            ->whereIn('service_id', array_map(fn (PlanningService $s): string => $s->id, $services))
            ->groupBy('service_id')
            ->selectRaw('service_id, COUNT(*) as total')
            ->pluck('total', 'service_id')
            ->all();

        return array_map(fn (PlanningService $s): ServiceViewData => new ServiceViewData(
            $s->id,
            $s->number,
            $s->name,
            $s->type,
            $s->status,
            $s->start_time,
            $s->end_time,
            $s->color,
            array_map(intval(...), $s->recurrence_days ?? []),
            $s->description,
            (int) ($comptes[$s->id] ?? 0),
            PersonData::of($s->created_by_user_id, $membres),
            $s->published_at,
            $s->created_at,
        ), $services);
    }
}
