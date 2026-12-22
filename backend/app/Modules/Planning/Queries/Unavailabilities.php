<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Planning\Data\PageInfoData;
use App\Modules\Planning\Data\PersonData;
use App\Modules\Planning\Data\UnavailabilityViewData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Models\PlanningUnavailability;
use App\Modules\Planning\Support\PeopleNames;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Unavailabilities
{
    public function __construct(private PeopleNames $noms) {}

    public function get(string $id): PlanningUnavailability
    {
        return (Str::isUuid($id) ? PlanningUnavailability::query()->find($id) : null) ?? throw ErrorCode::UnavailabilityNotFound->problem();
    }

    public function view(PlanningUnavailability $indisponibilite): UnavailabilityViewData
    {
        return $this->views([$indisponibilite])[0];
    }

    /**
     * Les indisponibilités qui touchent la période semi-ouverte [from, to), filtrées par approbation (`approved` ou `pending`).
     *
     * @return PageInfoData<UnavailabilityViewData>
     */
    public function page(?string $debut, ?string $fin, ?string $approbation, ?string $collaborateur, int $parPage): PageInfoData
    {
        $page = PlanningUnavailability::query()
            ->when($debut !== null, fn (Builder $q) => $q->where('end_on', '>=', $debut))
            ->when($fin !== null, fn (Builder $q) => $q->where('start_on', '<', $fin))
            ->when($approbation === 'approved', fn (Builder $q) => $q->whereNotNull('approved_at'))
            ->when($approbation === 'pending', fn (Builder $q) => $q->whereNull('approved_at'))
            ->when($collaborateur !== null, fn (Builder $q) => $q->where('user_id', $collaborateur))
            ->orderByDesc('start_on')
            ->orderBy('id')
            ->cursorPaginate($parPage);
        /** @var list<PlanningUnavailability> $lignes */
        $lignes = array_values($page->items());

        return new PageInfoData($this->views($lignes), $page->hasMorePages(), $page->nextCursor()?->encode());
    }

    /**
     * @param  list<PlanningUnavailability>  $lignes
     * @return list<UnavailabilityViewData>
     */
    public function views(array $lignes): array
    {
        $membres = $this->noms->members();

        return array_map(fn (PlanningUnavailability $u): UnavailabilityViewData => new UnavailabilityViewData(
            $u->id,
            $u->type,
            $u->start_on,
            $u->end_on,
            (int) CarbonImmutable::parse($u->start_on)->diffInDays(CarbonImmutable::parse($u->end_on), true) + 1,
            $u->reason,
            PersonData::of($u->user_id, $membres),
            $u->approved_by_user_id === null ? null : PersonData::of($u->approved_by_user_id, $membres),
            $u->approved_at,
            PersonData::of($u->created_by_user_id, $membres),
            $u->created_at,
        ), $lignes);
    }
}
