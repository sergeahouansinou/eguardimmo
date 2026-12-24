<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Data\NewTaskData;
use App\Modules\Housekeeping\Enums\ErrorCode;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\HousekeepingTaskItem;
use App\Modules\Housekeeping\Support\Assignees;
use App\Modules\Housekeeping\Support\Links;
use App\Modules\Housekeeping\Support\References;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

final readonly class CreateTask
{
    public function __construct(
        private Links $liens,
        private Assignees $responsables,
    ) {}

    /**
     * Rejouable par `client_id` : le même identifiant avec le même contenu rend la tâche déjà créée, avec un autre contenu il est refusé.
     *
     * @return array{task: HousekeepingTask, replayed: bool}
     */
    public function handle(string $userId, NewTaskData $donnees): array
    {
        if ($donnees->clientId !== null && ($existante = HousekeepingTask::query()->where('client_id', $donnees->clientId)->first()) !== null) {
            return $this->rejouer($existante, $donnees);
        }

        $this->liens->assert($donnees->propertyId, $donnees->unitId);
        $donnees->assigneeUserId === null || $this->responsables->assertAssignable($donnees->assigneeUserId);

        try {
            $tache = DB::transaction(function () use ($userId, $donnees): HousekeepingTask {
                $tache = new HousekeepingTask([
                    'reference' => References::next(),
                    'property_id' => $donnees->propertyId,
                    'unit_id' => $donnees->unitId,
                    'cleaning_type' => $donnees->cleaningType,
                    'priority' => $donnees->priority,
                    'status' => TaskStatus::Pending,
                    'scheduled_on' => $donnees->scheduledOn,
                    'assignee_user_id' => $donnees->assigneeUserId,
                    'assigned_at' => $donnees->assigneeUserId === null ? null : now(),
                    'notes' => $donnees->notes,
                    'client_id' => $donnees->clientId,
                    'created_by_user_id' => $userId,
                ]);
                $tache->save();

                foreach ($donnees->items as $position => $libelle) {
                    HousekeepingTaskItem::query()->create(['task_id' => $tache->id, 'position' => $position + 1, 'label' => $libelle]);
                }

                return $tache;
            });
        } catch (UniqueConstraintViolationException $erreur) {
            if ($donnees->clientId === null) {
                throw $erreur;
            }

            return $this->rejouer(HousekeepingTask::query()->where('client_id', $donnees->clientId)->firstOr(fn () => throw $erreur), $donnees);
        }

        return ['task' => $tache, 'replayed' => false];
    }

    /**
     * @return array{task: HousekeepingTask, replayed: bool}
     */
    private function rejouer(HousekeepingTask $existante, NewTaskData $donnees): array
    {
        $memes = $existante->property_id === $donnees->propertyId
            && $existante->unit_id === $donnees->unitId
            && $existante->cleaning_type === $donnees->cleaningType
            && $existante->priority === $donnees->priority
            && $existante->scheduled_on === $donnees->scheduledOn
            && $existante->assignee_user_id === $donnees->assigneeUserId
            && $existante->notes === $donnees->notes;

        if (! $memes) {
            throw ErrorCode::IdempotencyKeyReused->problem();
        }

        return ['task' => $existante, 'replayed' => true];
    }
}
