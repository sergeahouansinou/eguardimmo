<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Controllers\Organization;

use App\Modules\Incidents\Http\Requests\ListIncidentsRequest;
use App\Modules\Incidents\Http\Resources\IncidentResource;
use App\Modules\Incidents\Queries\Incidents;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListIncidentsController
{
    public function __invoke(ListIncidentsRequest $request, Incidents $incidents): AnonymousResourceCollection
    {
        $page = $incidents->page($request->filters());

        return IncidentResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor, 'counts' => $page->counts]]);
    }
}
