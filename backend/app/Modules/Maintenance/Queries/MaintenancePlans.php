<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Data\PlanFilters;
use App\Modules\Maintenance\Data\PlanLookups;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Models\InterventionChecklistItem;
use App\Modules\Maintenance\Models\MaintenancePlan;
use App\Modules\Organizations\PublicApi\MembershipDirectory;
use App\Shared\Database\LikePattern;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Support\Str;

final readonly class MaintenancePlans
{
    public function __construct(private MembershipDirectory $equipe) {}

    /**
     * @return CursorPaginator<int, MaintenancePlan>
     */
    public function page(PlanFilters $filtres): CursorPaginator
    {
        return MaintenancePlan::query()->with(['equipment', 'items'])
            ->when($filtres->active !== null, fn (Builder $q) => $q->where('is_active', $filtres->active))
            ->when($filtres->equipmentId !== null, fn (Builder $q) => $q->where('equipment_id', $filtres->equipmentId))
            ->when($filtres->search !== null, function (Builder $q) use ($filtres): void {
                $motif = LikePattern::contains((string) $filtres->search);
                $q->where(fn (Builder $groupe) => $groupe
                    ->whereRaw("LOWER(title) LIKE ? ESCAPE '!'", [$motif])
                    ->orWhereRaw("LOWER(reference) LIKE ? ESCAPE '!'", [$motif])
                    ->orWhereHas('equipment', fn (Builder $e) => $e->whereRaw("LOWER(name) LIKE ? ESCAPE '!'", [$motif])));
            })
            ->orderByDesc('id')
            ->cursorPaginate($filtres->perPage, cursor: $filtres->cursor === null ? null : Cursor::fromEncoded($filtres->cursor));
    }

    public function get(string $id): MaintenancePlan
    {
        return (Str::isUuid($id) ? MaintenancePlan::query()->with(['equipment', 'items'])->whereKey($id)->first() : null) ?? throw ErrorCode::PlanNotFound->problem();
    }

    /**
     * Responsables (membres actifs) et, par plan, l'état de chaque point de la dernière intervention qu'il a générée.
     *
     * @param  iterable<MaintenancePlan>  $plans
     */
    public function lookups(iterable $plans): PlanLookups
    {
        $ids = [];
        $responsables = [];

        foreach ($plans as $plan) {
            $ids[] = $plan->id;

            if ($plan->assignee_user_id !== null) {
                $responsables[$plan->assignee_user_id] = true;
            }
        }

        $noms = [];

        if ($responsables !== []) {
            foreach ($this->equipe->activeTeam() as $membre) {
                if (isset($responsables[$membre->userId])) {
                    $noms[$membre->userId] = trim($membre->firstName.' '.$membre->lastName);
                }
            }
        }

        return new PlanLookups($noms, $ids === [] ? [] : $this->done($ids));
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, array<int, bool>>
     */
    private function done(array $ids): array
    {
        $dernieres = Intervention::query()->whereIn('maintenance_plan_id', $ids)->toBase()
            ->selectRaw('maintenance_plan_id, MAX(id) AS derniere')->groupBy('maintenance_plan_id')->pluck('derniere', 'maintenance_plan_id')->all();

        if ($dernieres === []) {
            return [];
        }

        $planParIntervention = array_flip(array_map(strval(...), $dernieres));
        $etat = [];

        foreach (InterventionChecklistItem::query()->whereIn('intervention_id', array_keys($planParIntervention))->get(['intervention_id', 'position', 'done']) as $point) {
            $etat[(string) $planParIntervention[$point->intervention_id]][$point->position] = $point->done;
        }

        return $etat;
    }
}
