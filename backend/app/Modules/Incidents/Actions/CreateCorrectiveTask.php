<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Actions;

use App\Modules\Incidents\Data\IncidentTaskViewData;
use App\Modules\Incidents\Data\NewCorrectiveTaskData;
use App\Modules\Incidents\Enums\ErrorCode;
use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Models\Incident;
use App\Modules\Incidents\Models\IncidentTask;
use App\Modules\Incidents\Support\IncidentTaskViews;
use App\Modules\Planning\Data\NewTaskData;
use App\Modules\Planning\Enums\TaskPriority;
use App\Modules\Planning\PublicApi\CorrectiveTasks;
use Illuminate\Support\Facades\DB;

final readonly class CreateCorrectiveTask
{
    public function __construct(
        private CorrectiveTasks $taches,
        private IncidentTaskViews $vues,
    ) {}

    /**
     * La tâche est créée par Planning (mêmes règles que son propre point d'entrée) puis liée à l'incident dans la même transaction.
     * Rejeu par `client_id` : la tâche déjà créée pour cet incident est rendue ; un identifiant déjà pris par une autre tâche est refusé.
     *
     * @return array{task: IncidentTaskViewData, replayed: bool}
     */
    public function handle(string $userId, Incident $incident, NewCorrectiveTaskData $donnees): array
    {
        return DB::transaction(function () use ($userId, $incident, $donnees): array {
            $verrouille = Incident::query()->whereKey($incident->id)->lockForUpdate()->firstOrFail();

            $resultat = $this->taches->create($userId, new NewTaskData(
                title: $donnees->title,
                dueOn: $donnees->dueOn,
                assigneeUserId: $donnees->assigneeUserId,
                remindDaysBefore: $donnees->remindDaysBefore,
                propertyId: $verrouille->property_id,
                unitId: $verrouille->unit_id,
                leaseId: $verrouille->lease_id,
                clientId: $donnees->clientId,
                priority: self::priority($verrouille->priority),
            ));
            $tache = $resultat['task'];
            $lie = IncidentTask::query()->where('incident_id', $verrouille->id)->where('task_id', $tache->id)->exists();

            if ($resultat['replayed']) {
                $lie || throw ErrorCode::IdempotencyKeyReused->problem();
            } else {
                IncidentTask::query()->create(['incident_id' => $verrouille->id, 'task_id' => $tache->id]);
            }

            return ['task' => $this->vues->map($tache), 'replayed' => $resultat['replayed']];
        });
    }

    private static function priority(IncidentPriority $priorite): TaskPriority
    {
        return match ($priorite) {
            IncidentPriority::High => TaskPriority::Urgent,
            IncidentPriority::Medium => TaskPriority::Normal,
            IncidentPriority::Low => TaskPriority::Low,
        };
    }
}
