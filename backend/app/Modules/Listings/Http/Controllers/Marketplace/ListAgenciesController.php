<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListAgenciesRequest;
use App\Modules\Listings\Http\Resources\AgencyCardResource;
use App\Modules\Listings\Queries\PublicAgencies;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAgenciesController
{
    public function __invoke(ListAgenciesRequest $request, PublicAgencies $agences): AnonymousResourceCollection
    {
        $page = $agences->page($request->filters());

        return AgencyCardResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
