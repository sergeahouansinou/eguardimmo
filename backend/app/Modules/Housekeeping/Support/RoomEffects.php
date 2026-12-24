<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Support;

use App\Modules\Housekeeping\Enums\RoomCondition;
use App\Modules\Housekeeping\Enums\Transition;
use App\Modules\Housekeeping\Models\HousekeepingTask;
use App\Modules\Housekeeping\Models\RoomState;

/**
 * Effet d'un changement de statut sur l'état du lot : terminer rend le lot propre et date le nettoyage, valider l'inspection
 * le passe à « inspecté », rouvrir le déclare sale. « Hors service » et « indisponible » sont posés à la main et ne se lèvent
 * jamais d'eux-mêmes. Une tâche sans lot (logement entier) ne change l'état d'aucun lot.
 */
final class RoomEffects
{
    public static function apply(HousekeepingTask $tache, Transition $transition): void
    {
        if ($tache->unit_id === null) {
            return;
        }

        $cible = match ($transition) {
            Transition::Complete => RoomCondition::Clean,
            Transition::Inspect => RoomCondition::Inspected,
            Transition::Reopen => RoomCondition::Dirty,
            default => null,
        };

        if ($cible === null) {
            return;
        }

        $etat = RoomState::query()->where('unit_id', $tache->unit_id)->lockForUpdate()->first() ?? new RoomState(['unit_id' => $tache->unit_id, 'condition' => RoomCondition::Clean]);

        if (! $etat->condition->isBlocked()) {
            $etat->condition = $cible;
        }

        if ($transition === Transition::Complete) {
            $etat->last_cleaned_at = $tache->completed_at;
        }

        $etat->save();
    }
}
