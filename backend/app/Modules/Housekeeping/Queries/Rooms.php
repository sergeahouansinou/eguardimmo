<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Queries;

use App\Modules\Housekeeping\Data\RoomViewData;
use App\Modules\Housekeeping\Enums\RoomCondition;
use App\Modules\Housekeeping\Models\RoomState;
use App\Modules\Properties\Data\PortfolioUnitData;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Shared\Http\ListWindow;

final readonly class Rooms
{
    public function __construct(private UnitDirectory $lots) {}

    /**
     * Tous les lots actifs de l'organisation avec leur état ; un lot sans état enregistré est propre.
     *
     * @return list<RoomViewData>
     */
    public function all(?RoomCondition $condition, ?string $terme): array
    {
        $etats = RoomState::query()->get()->keyBy('unit_id');
        $pieces = [];

        foreach ($this->lots->portfolio() as $ligne) {
            $piece = $this->view($ligne, $etats->get($ligne->unit->id));

            if (($condition === null || $piece->condition === $condition) && ListWindow::found([$piece->reference, $piece->propertyName], $terme)) {
                $pieces[] = $piece;
            }
        }

        usort($pieces, fn (RoomViewData $a, RoomViewData $b): int => ListWindow::compare($a->propertyName, $b->propertyName, false) ?: ListWindow::compare($a->reference, $b->reference, false));

        return $pieces;
    }

    /**
     * Lève unit_not_found hors de l'organisation courante.
     */
    public function one(string $unitId): RoomViewData
    {
        return $this->view($this->lots->portfolioUnit($unitId), RoomState::query()->where('unit_id', $unitId)->first());
    }

    private function view(PortfolioUnitData $ligne, ?RoomState $etat): RoomViewData
    {
        $unite = $ligne->unit;

        return new RoomViewData($unite->id, $unite->reference, $unite->propertyId, $unite->propertyName, $etat === null ? RoomCondition::Clean : $etat->condition, $etat?->note, $etat?->last_cleaned_at);
    }
}
