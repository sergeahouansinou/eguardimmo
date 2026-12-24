<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Controllers\Organization;

use App\Modules\Inventory\Http\Requests\ListMovementsRequest;
use App\Modules\Inventory\Http\Resources\MovementResource;
use App\Modules\Inventory\Queries\Movements;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListMovementsController
{
    public function __invoke(ListMovementsRequest $request, Movements $mouvements): AnonymousResourceCollection
    {
        $page = $mouvements->page($request->filters());

        return MovementResource::collection($page->rows)->additional(['meta' => $page->meta]);
    }
}
