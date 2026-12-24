<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Http\Requests\ListRoomsRequest;
use App\Modules\Housekeeping\Http\Resources\RoomResource;
use App\Modules\Housekeeping\Queries\Rooms;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListRoomsController
{
    public function __invoke(ListRoomsRequest $request, Rooms $pieces): AnonymousResourceCollection
    {
        return RoomResource::collection($pieces->all($request->condition(), $request->term()));
    }
}
