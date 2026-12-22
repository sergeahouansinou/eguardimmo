<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Support;

use App\Modules\Incidents\Data\IncidentTaskViewData;
use App\Modules\Incidents\Models\IncidentTask;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Planning\Data\TaskViewData;
use App\Modules\Planning\PublicApi\CorrectiveTasks;

/**
 * Tâches de Planning liées à un incident, dans l'ordre de leur création.
 */
final readonly class IncidentTaskViews
{
    public function __construct(
        private CorrectiveTasks $taches,
        private OrganizationDirectory $organisation,
        private IncidentViews $vues,
    ) {}

    /**
     * @return list<IncidentTaskViewData>
     */
    public function of(string $incidentId): array
    {
        /** @var list<string> $ids */
        $ids = IncidentTask::query()->where('incident_id', $incidentId)->orderBy('created_at')->orderBy('id')->pluck('task_id')->all();

        if ($ids === []) {
            return [];
        }

        $vues = $this->taches->find($ids);
        $equipe = $this->vues->team();

        return array_map(fn (string $id): IncidentTaskViewData => $this->map($vues[$id], $equipe), $ids);
    }

    /**
     * @param  array<string, string>|null  $equipe
     */
    public function map(TaskViewData $tache, ?array $equipe = null): IncidentTaskViewData
    {
        $equipe ??= $this->vues->team();

        return new IncidentTaskViewData(
            id: $tache->id,
            title: $tache->title,
            status: $tache->status->value,
            dueOn: $tache->dueOn,
            doneOn: $tache->doneAt?->setTimezone($this->organisation->timezone())->toDateString(),
            assignee: IncidentViews::person($tache->assigneeUserId, $equipe),
        );
    }
}
