<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListAgencyListingsRequest;
use App\Modules\Listings\Http\Resources\ListingCardResource;
use App\Modules\Listings\Queries\PublicAgencies;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAgencyListingsController
{
    public function __invoke(string $ref, ListAgencyListingsRequest $request, PublicAgencies $agences): AnonymousResourceCollection
    {
        $page = $agences->listings($ref, $request->kind(), $request->limit(), $request->afterCursor());

        return ListingCardResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
