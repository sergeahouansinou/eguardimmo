<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\MapListingsRequest;
use App\Modules\Listings\Http\Resources\ListingCardResource;
use App\Modules\Listings\Queries\MapListings;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class MapListingsController
{
    public function __invoke(MapListingsRequest $request, MapListings $carte): AnonymousResourceCollection
    {
        $resultat = $carte->handle($request->filters(), $request->bounds());

        return ListingCardResource::collection($resultat->items)->additional(['meta' => ['total' => $resultat->total, 'truncated' => $resultat->truncated]]);
    }
}
