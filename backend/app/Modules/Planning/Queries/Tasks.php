<?php

declare(strict_types=1);

namespace App\Modules\Planning\Queries;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Planning\Data\TaskFilters;
use App\Modules\Planning\Data\TaskPageData;
use App\Modules\Planning\Data\TaskViewData;
use App\Modules\Planning\Enums\ErrorCode;
use App\Modules\Planning\Enums\TaskStatus;
use App\Modules\Planning\Enums\TaskTab;
use App\Modules\Planning\Models\PlanningTask;
use App\Modules\Planning\Support\LinkLabels;
use App\Modules\Planning\Support\LinkSearch;
use App\Modules\Planning\Support\PeopleNames;
use App\Shared\Database\LikePattern;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Tasks
{
    public function __construct(
        private PeopleNames $noms,
        private OrganizationDirectory $organisation,
        private LinkLabels $libelles,
        private LinkSearch $recherche,
    ) {}

    public function get(string $id): PlanningTask
    {
        return (Str::isUuid($id) ? PlanningTask::query()->find($id) : null) ?? throw ErrorCode::TaskNotFound->problem();
    }

    public function view(PlanningTask $tache): TaskViewData
    {
        return $this->views([$tache])[0];
    }

    public function page(TaskFilters $filtres): TaskPageData
    {
        $aujourdhui = $this->aujourdhui();
        $base = $this->filtered($filtres, $aujourdhui);
        $tabs = $this->tabs($base, $filtres->viewerUserId, $aujourdhui);

        $requete = (clone $base)
            ->when($filtres->status === null && ! $filtres->withCancelled, fn (Builder $q) => $q->whereIn('status', [TaskStatus::Open->value, TaskStatus::Done->value]))
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status?->value))
            ->when($filtres->overdue || $filtres->tab === TaskTab::Overdue, fn (Builder $q) => $q->where('status', TaskStatus::Open->value)->where('due_on', '<', $aujourdhui))
            ->when($filtres->tab === TaskTab::Mine, fn (Builder $q) => $q->where('assignee_user_id', $filtres->viewerUserId))
            ->when($filtres->tab === TaskTab::Done, fn (Builder $q) => $q->where('status', TaskStatus::Done->value))
            ->orderBy('due_on')
            ->orderBy('id');

        if ($filtres->page !== null) {
            $page = $requete->paginate($filtres->perPage, ['*'], 'page', $filtres->page);
            /** @var list<PlanningTask> $taches */
            $taches = array_values($page->items());

            return new TaskPageData($this->views($taches), $page->hasMorePages(), null, $tabs, [
                'page' => $page->currentPage(), 'per_page' => $page->perPage(), 'total' => $page->total(), 'last_page' => $page->lastPage(),
            ]);
        }

        $page = $requete->cursorPaginate($filtres->perPage);
        /** @var list<PlanningTask> $taches */
        $taches = array_values($page->items());

        return new TaskPageData($this->views($taches), $page->hasMorePages(), $page->nextCursor()?->encode(), $tabs);
    }

    /**
     * @param  list<PlanningTask>  $taches
     * @return list<TaskViewData>
     */
    public function views(array $taches): array
    {
        $membres = $this->noms->members();
        $equipe = $this->noms->team();
        $nom = fn (?string $id): ?string => $id === null || ($equipe[$id] ?? '') === '' ? null : $equipe[$id];

        $aujourdhui = $this->aujourdhui();
        $libelles = $this->libelles->of(
            array_map(fn (PlanningTask $t): ?string => $t->unit_id, $taches),
            array_map(fn (PlanningTask $t): ?string => $t->property_id, $taches),
            array_map(fn (PlanningTask $t): ?string => $t->lease_id, $taches),
            CarbonImmutable::parse($aujourdhui),
        );

        return array_map(fn (PlanningTask $t): TaskViewData => new TaskViewData(
            $t->id,
            $t->title,
            $t->due_on->toDateString(),
            $t->status,
            $t->status === TaskStatus::Open && $t->due_on->toDateString() < $aujourdhui,
            $t->assignee_user_id,
            $t->assignee_user_id === null ? null : isset($equipe[$t->assignee_user_id]),
            $t->done_at,
            $t->done_by_user_id,
            $t->remind_days_before,
            $t->property_id,
            $t->unit_id,
            $t->lease_id,
            $t->created_by_user_id,
            $t->lock_version,
            $t->priority,
            $t->assignee_user_id === null || ($equipe[$t->assignee_user_id] ?? '') === '' ? null : $equipe[$t->assignee_user_id],
            $t->property_id === null ? null : ($libelles->properties[$t->property_id] ?? null),
            $t->unit_id === null ? null : ($libelles->units[$t->unit_id]->reference ?? null),
            $t->lease_id === null ? [] : ($libelles->tenants[$t->lease_id] ?? []),
            $t->created_at,
            $nom($t->created_by_user_id),
            $nom($t->done_by_user_id),
            $t->assignee_user_id === null ? null : ($membres[$t->assignee_user_id]->role->value ?? null),
        ), $taches);
    }

    /**
     * Filtres et recherche communs à la page et aux compteurs d'onglet ; ni statut ni onglet.
     *
     * @return Builder<PlanningTask>
     */
    private function filtered(TaskFilters $filtres, string $aujourdhui): Builder
    {
        return PlanningTask::query()
            ->when($filtres->assigneeUserId !== null, fn (Builder $q) => $q->where('assignee_user_id', $filtres->assigneeUserId))
            ->when($filtres->propertyId !== null, fn (Builder $q) => $q->where('property_id', $filtres->propertyId))
            ->when($filtres->unitId !== null, fn (Builder $q) => $q->where('unit_id', $filtres->unitId))
            ->when($filtres->priority !== null, fn (Builder $q) => $q->where('priority', $filtres->priority?->value))
            ->when($filtres->dueFrom !== null, fn (Builder $q) => $q->where('due_on', '>=', $filtres->dueFrom))
            ->when($filtres->dueTo !== null, fn (Builder $q) => $q->where('due_on', '<', $filtres->dueTo))
            ->when($filtres->search !== null, fn (Builder $q) => $this->searching($q, $filtres, $aujourdhui));
    }

    /**
     * @param  Builder<PlanningTask>  $requete
     */
    private function searching(Builder $requete, TaskFilters $filtres, string $aujourdhui): void
    {
        $terme = (string) $filtres->search;
        $dans = $filtres->searchIn;
        $biens = in_array($dans, ['all', 'property'], true) ? $this->recherche->properties(PlanningTask::query(), $terme) : ['units' => [], 'properties' => []];
        $baux = in_array($dans, ['all', 'tenant'], true) ? $this->recherche->leasesOfTenants(PlanningTask::query(), $terme, CarbonImmutable::parse($aujourdhui)) : [];

        $responsables = in_array($dans, ['all', 'assignee'], true) ? $this->assigneesNamed($terme) : [];

        $requete->where(function (Builder $q) use ($dans, $terme, $biens, $baux, $responsables): void {
            $q->whereIn('lease_id', $baux)->orWhereIn('unit_id', $biens['units'])->orWhereIn('property_id', $biens['properties'])->orWhereIn('assignee_user_id', $responsables);

            if (in_array($dans, ['all', 'title'], true)) {
                $q->orWhereRaw("LOWER(title) LIKE ? ESCAPE '!'", [LikePattern::contains($terme)]);
            }
        });
    }

    /**
     * @return list<string> membres actifs dont le nom contient le terme
     */
    private function assigneesNamed(string $terme): array
    {
        $trouves = [];

        foreach ($this->noms->team() as $id => $nom) {
            if (mb_stripos($nom, $terme) !== false) {
                $trouves[] = $id;
            }
        }

        return $trouves;
    }

    /**
     * @param  Builder<PlanningTask>  $base
     * @return array{mine: int, team: int, overdue: int, done: int, open: int}
     */
    private function tabs(Builder $base, string $userId, string $aujourdhui): array
    {
        $ouverte = TaskStatus::Open->value;
        $faite = TaskStatus::Done->value;
        $ligne = (clone $base)->toBase()->selectRaw(
            'SUM(CASE WHEN assignee_user_id = ? AND status IN (?, ?) THEN 1 ELSE 0 END) AS mine, '
            .'SUM(CASE WHEN status IN (?, ?) THEN 1 ELSE 0 END) AS team, '
            .'SUM(CASE WHEN status = ? AND due_on < ? THEN 1 ELSE 0 END) AS overdue, '
            .'SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS done, '
            .'SUM(CASE WHEN status = ? THEN 1 ELSE 0 END) AS open',
            [$userId, $ouverte, $faite, $ouverte, $faite, $ouverte, $aujourdhui, $faite, $ouverte],
        )->first();

        return [
            'mine' => (int) ($ligne->mine ?? 0),
            'team' => (int) ($ligne->team ?? 0),
            'overdue' => (int) ($ligne->overdue ?? 0),
            'done' => (int) ($ligne->done ?? 0),
            'open' => (int) ($ligne->open ?? 0),
        ];
    }

    private function aujourdhui(): string
    {
        return CarbonImmutable::now($this->organisation->timezone())->toDateString();
    }
}
