<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Actions\SetRoomCondition;
use App\Modules\Housekeeping\Http\Requests\SetRoomConditionRequest;
use App\Modules\Housekeeping\Http\Resources\RoomResource;
use App\Modules\Housekeeping\Queries\Rooms;

final class SetRoomConditionController
{
    public function __invoke(string $unit, SetRoomConditionRequest $request, SetRoomCondition $poser, Rooms $pieces): RoomResource
    {
        $poser->handle($unit, $request->condition(), $request->note());

        return new RoomResource($pieces->one($unit));
    }
}
