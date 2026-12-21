<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\CountListingsRequest;
use App\Modules\Listings\Queries\PublicListings;
use Illuminate\Http\JsonResponse;

final class CountListingsController
{
    public function __invoke(CountListingsRequest $request, PublicListings $annonces): JsonResponse
    {
        return response()->json(['data' => ['count' => $annonces->count($request->filters())]]);
    }
}
