<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Requests\ListUnavailabilitiesRequest;
use App\Modules\Planning\Http\Resources\UnavailabilityResource;
use App\Modules\Planning\Queries\Unavailabilities;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListUnavailabilitiesController
{
    public function __invoke(ListUnavailabilitiesRequest $request, Unavailabilities $indisponibilites): AnonymousResourceCollection
    {
        $userId = (string) $request->user()?->getAuthIdentifier();
        $page = $indisponibilites->page($request->from(), $request->to(), $request->approval(), $request->collaborator($userId), $request->perPage());

        return UnavailabilityResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
