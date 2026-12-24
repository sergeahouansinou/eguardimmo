<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Support;

use App\Modules\Housekeeping\Models\HousekeepingTask;

/**
 * Répartition équitable : chaque tâche non assignée va au membre le moins chargé le jour même, puis au moins chargé au total,
 * puis au premier par identifiant (résultat reproductible). La charge de départ compte les tâches déjà confiées et ouvertes.
 */
final class AutoAssignment
{
    /**
     * @param  list<HousekeepingTask>  $aAssigner  triées par date puis priorité décroissante
     * @param  list<string>  $membres  identifiants de compte des membres éligibles
     * @param  list<HousekeepingTask>  $enCours  tâches déjà confiées et ouvertes
     * @return array<string, string> membre choisi par identifiant de tâche
     */
    public static function plan(array $aAssigner, array $membres, array $enCours): array
    {
        if ($membres === []) {
            return [];
        }

        sort($membres);
        $parJour = [];
        $total = array_fill_keys($membres, 0);

        foreach ($enCours as $tache) {
            if ($tache->assignee_user_id !== null && isset($total[$tache->assignee_user_id])) {
                $total[$tache->assignee_user_id]++;
                $parJour[$tache->scheduled_on][$tache->assignee_user_id] = ($parJour[$tache->scheduled_on][$tache->assignee_user_id] ?? 0) + 1;
            }
        }

        $choix = [];

        foreach ($aAssigner as $tache) {
            $jour = $tache->scheduled_on;
            $retenu = $membres[0];

            foreach ($membres as $membre) {
                $charge = [$parJour[$jour][$membre] ?? 0, $total[$membre]];

                if ($charge < [$parJour[$jour][$retenu] ?? 0, $total[$retenu]]) {
                    $retenu = $membre;
                }
            }

            $choix[$tache->id] = $retenu;
            $total[$retenu]++;
            $parJour[$jour][$retenu] = ($parJour[$jour][$retenu] ?? 0) + 1;
        }

        return $choix;
    }
}
