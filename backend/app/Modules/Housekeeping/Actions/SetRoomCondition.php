<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Actions;

use App\Modules\Housekeeping\Enums\RoomCondition;
use App\Modules\Housekeeping\Models\RoomState;
use App\Modules\Housekeeping\Queries\Rooms;
use Illuminate\Support\Facades\DB;

final readonly class SetRoomCondition
{
    public function __construct(private Rooms $pieces) {}

    /**
     * Pose l'état d'un lot à la main (hors service, indisponible, sale…) avec son motif. Lève unit_not_found hors de l'organisation.
     */
    public function handle(string $unitId, RoomCondition $condition, ?string $note): void
    {
        $this->pieces->one($unitId);

        DB::transaction(function () use ($unitId, $condition, $note): void {
            $etat = RoomState::query()->where('unit_id', $unitId)->lockForUpdate()->first() ?? new RoomState(['unit_id' => $unitId]);
            $etat->forceFill(['condition' => $condition, 'note' => $note])->save();
        });
    }
}
