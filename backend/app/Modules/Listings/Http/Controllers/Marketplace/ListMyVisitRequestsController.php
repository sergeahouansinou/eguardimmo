<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListMyVisitRequestsRequest;
use App\Modules\Listings\Http\Resources\VisitHistoryResource;
use App\Modules\Listings\Queries\MyVisitRequests;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListMyVisitRequestsController
{
    public function __invoke(ListMyVisitRequestsRequest $request, MyVisitRequests $demandes): AnonymousResourceCollection
    {
        $page = $demandes->page((string) $request->user()?->getAuthIdentifier(), $request->perPage(), $request->cursorValue());

        return VisitHistoryResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
