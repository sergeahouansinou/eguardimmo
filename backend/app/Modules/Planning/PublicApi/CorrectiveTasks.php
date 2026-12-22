<?php

declare(strict_types=1);

namespace App\Modules\Planning\PublicApi;

use App\Modules\Planning\Actions\CreateTask;
use App\Modules\Planning\Data\NewTaskData;
use App\Modules\Planning\Data\TaskViewData;
use App\Modules\Planning\Queries\Tasks;

/**
 * Tâches de Planning créées ou lues pour un autre module (tâches correctives d'un incident). Suppose un contexte d'organisation.
 */
final readonly class CorrectiveTasks
{
    public function __construct(
        private CreateTask $creer,
        private Tasks $taches,
    ) {}

    /**
     * Même règles que `POST /planning/tasks` : liens vérifiés, responsable membre actif, rejeu par `client_id`.
     *
     * @return array{task: TaskViewData, replayed: bool}
     */
    public function create(string $userId, NewTaskData $donnees): array
    {
        $resultat = $this->creer->handle($userId, $donnees);

        return ['task' => $this->taches->view($resultat['task']), 'replayed' => $resultat['replayed']];
    }

    /**
     * Lève planning_task_not_found si une tâche est inconnue ou hors de l'organisation courante.
     *
     * @param  list<string>  $ids
     * @return array<string, TaskViewData> par identifiant
     */
    public function find(array $ids): array
    {
        $vues = $this->taches->views(array_map(fn (string $id) => $this->taches->get($id), $ids));
        $resultat = [];

        foreach ($vues as $vue) {
            $resultat[$vue->id] = $vue;
        }

        return $resultat;
    }
}
