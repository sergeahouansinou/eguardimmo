<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Queries;

use App\Modules\Housekeeping\Data\ChecklistItemData;
use App\Modules\Housekeeping\Data\TaskFilters;
use App\Modules\Housekeeping\Data\TaskPageData;
use App\Modules\Housekeeping\Data\TaskViewData;
use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\HousekeepingTaskItem;
use App\Modules\Housekeeping\Support\Assignees;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Database\LikePattern;
use App\Shared\Http\ListWindow;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Tasks
{
    public function __construct(
        private Assignees $responsables,
        private UnitDirectory $lots,
    ) {}

    public function get(string $id): HousekeepingTask
    {
        return (Str::isUuid($id) ? HousekeepingTask::query()->find($id) : null) ?? throw ErrorCode::TaskNotFound->problem();
    }

    public function view(HousekeepingTask $tache): TaskViewData
    {
        return $this->views([$tache], true)[0];
    }

    public function page(TaskFilters $filtres): TaskPageData
    {
        $page = $this->filtered($filtres)
            ->orderByDesc('scheduled_on')
            ->orderBy('id')
            ->cursorPaginate($filtres->perPage);
        /** @var list<HousekeepingTask> $taches */
        $taches = array_values($page->items());

        return new TaskPageData($this->views($taches, false), $page->hasMorePages(), $page->nextCursor()?->encode());
    }

    /**
     * @param  list<HousekeepingTask>  $taches
     * @return list<TaskViewData>
     */
    public function views(array $taches, bool $avecChecklist): array
    {
        $equipe = $this->responsables->names();
        $lots = $this->lots->findMany(array_values(array_unique(array_filter(array_map(fn (HousekeepingTask $t): ?string => $t->unit_id, $taches)))));
        $biens = $this->lots->findProperties(array_values(array_unique(array_map(fn (HousekeepingTask $t): string => $t->property_id, $taches))));
        $villes = $this->cities($taches, $lots);
        $elements = $this->checklists($taches, $avecChecklist);

        return array_map(function (HousekeepingTask $t) use ($equipe, $lots, $biens, $villes, $elements, $avecChecklist): TaskViewData {
            $liste = $elements[$t->id] ?? ['items' => [], 'total' => 0, 'done' => 0];
            $nom = fn (?string $id): ?string => $id === null || ($equipe[$id] ?? '') === '' ? null : $equipe[$id];

            return new TaskViewData(
                $t->id,
                $t->reference,
                $t->status,
                $t->cleaning_type,
                $t->priority,
                $t->scheduled_on,
                $t->property_id,
                isset($biens[$t->property_id]) ? $biens[$t->property_id]->name : null,
                $villes[$t->property_id] ?? null,
                $t->unit_id,
                $t->unit_id === null ? null : ($lots[$t->unit_id]->reference ?? null),
                $t->assignee_user_id,
                $nom($t->assignee_user_id),
                $t->assignee_user_id === null ? null : isset($equipe[$t->assignee_user_id]),
                $t->assigned_at,
                $t->started_at,
                $t->completed_at,
                $t->inspected_at,
                $t->inspected_by_user_id,
                $nom($t->inspected_by_user_id),
                $t->status->isDone() && $t->started_at !== null && $t->completed_at !== null
                    ? max(0, (int) round(($t->completed_at->getTimestamp() - $t->started_at->getTimestamp()) / 60))
                    : null,
                $t->notes,
                $liste['done'],
                $liste['total'],
                $avecChecklist ? $liste['items'] : null,
                $t->created_by_user_id,
            );
        }, $taches);
    }

    /**
     * @return Builder<HousekeepingTask>
     */
    private function filtered(TaskFilters $filtres): Builder
    {
        return HousekeepingTask::query()
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status?->value))
            ->when($filtres->assigneeUserId !== null, fn (Builder $q) => $q->where('assignee_user_id', $filtres->assigneeUserId))
            ->when($filtres->propertyId !== null, fn (Builder $q) => $q->where('property_id', $filtres->propertyId))
            ->when($filtres->unitId !== null, fn (Builder $q) => $q->where('unit_id', $filtres->unitId))
            ->when($filtres->priority !== null, fn (Builder $q) => $q->where('priority', $filtres->priority?->value))
            ->when($filtres->cleaningType !== null, fn (Builder $q) => $q->where('cleaning_type', $filtres->cleaningType?->value))
            ->when($filtres->scheduledFrom !== null, fn (Builder $q) => $q->where('scheduled_on', '>=', $filtres->scheduledFrom))
            ->when($filtres->scheduledTo !== null, fn (Builder $q) => $q->where('scheduled_on', '<', ListWindow::dayAfter((string) $filtres->scheduledTo)))
            ->when($filtres->search !== null, fn (Builder $q) => $this->searching($q, (string) $filtres->search));
    }

    /**
     * Les libellés des biens et des lots appartiennent à Properties, ceux des membres à Organizations : ils se comparent en PHP sur
     * les seuls liens réellement portés par des tâches.
     *
     * @param  Builder<HousekeepingTask>  $requete
     */
    private function searching(Builder $requete, string $terme): void
    {
        $liens = HousekeepingTask::query()->toBase()->select(['unit_id', 'property_id', 'assignee_user_id'])->distinct()->get();
        $lots = $this->lots->findMany(array_values(array_unique(array_filter($liens->pluck('unit_id')->all()))));
        $biens = $this->lots->findProperties(array_values(array_unique($liens->pluck('property_id')->all())));
        $equipe = $this->responsables->names();

        $unites = array_keys(array_filter($lots, fn (UnitData $l): bool => ListWindow::found([$l->reference], $terme)));
        $sites = array_keys(array_filter($biens, fn ($b): bool => ListWindow::found([$b->name], $terme)));
        $membres = array_keys(array_filter($equipe, fn (string $nom): bool => ListWindow::found([$nom], $terme)));

        $requete->where(function (Builder $q) use ($terme, $unites, $sites, $membres): void {
            $q->whereRaw("LOWER(reference) LIKE ? ESCAPE '!'", [LikePattern::contains($terme)])
                ->orWhereIn('unit_id', $unites)
                ->orWhereIn('property_id', $sites)
                ->orWhereIn('assignee_user_id', $membres);
        });
    }

    /**
     * @param  list<HousekeepingTask>  $taches
     * @param  array<string, UnitData>  $lots
     * @return array<string, string> ville par identifiant de bien
     */
    private function cities(array $taches, array $lots): array
    {
        $villes = [];

        foreach ($taches as $t) {
            if (isset($villes[$t->property_id])) {
                continue;
            }

            $unite = $t->unit_id !== null ? ($lots[$t->unit_id] ?? null) : null;
            $unite ??= $this->lots->ofProperty($t->property_id)[0] ?? null;

            if ($unite !== null) {
                $villes[$t->property_id] = $unite->address['city'];
            }
        }

        return $villes;
    }

    /**
     * @param  list<HousekeepingTask>  $taches
     * @return array<string, array{items: list<ChecklistItemData>, total: int, done: int}>
     */
    private function checklists(array $taches, bool $avecChecklist): array
    {
        $ids = array_map(fn (HousekeepingTask $t): string => $t->id, $taches);

        if ($ids === []) {
            return [];
        }

        $resultat = [];

        if ($avecChecklist) {
            foreach (HousekeepingTaskItem::query()->whereIn('task_id', $ids)->orderBy('position')->get() as $element) {
                $resultat[$element->task_id]['items'][] = new ChecklistItemData($element->id, $element->label, $element->done_at !== null);
            }

            foreach ($resultat as $id => $ligne) {
                $resultat[$id]['total'] = count($ligne['items']);
                $resultat[$id]['done'] = count(array_filter($ligne['items'], fn (ChecklistItemData $i): bool => $i->done));
            }

            return $resultat;
        }

        foreach (HousekeepingTaskItem::query()->toBase()->whereIn('task_id', $ids)->groupBy('task_id')
            ->selectRaw('task_id, COUNT(*) AS total, SUM(CASE WHEN done_at IS NOT NULL THEN 1 ELSE 0 END) AS done')->get() as $ligne) {
            $resultat[(string) $ligne->task_id] = ['items' => [], 'total' => (int) $ligne->total, 'done' => (int) $ligne->done];
        }

        return $resultat;
    }
}
