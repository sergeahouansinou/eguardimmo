<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Controllers\Organization;

use App\Modules\Planning\Http\Requests\ListServicesRequest;
use App\Modules\Planning\Http\Resources\ServiceResource;
use App\Modules\Planning\Queries\Services;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListServicesController
{
    public function __invoke(ListServicesRequest $request, Services $services): AnonymousResourceCollection
    {
        $page = $services->page($request->status(), $request->perPage());

        return ServiceResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
