<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Http\Requests\ListingOverviewRequest;
use App\Modules\Listings\Http\Resources\ListingResource;
use App\Modules\Listings\Queries\ListingOverview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowListingOverviewController
{
    public function __invoke(ListingOverviewRequest $request, ListingOverview $annonces): JsonResponse
    {
        $filtres = $request->filters();
        $jour = CarbonImmutable::today();
        $page = $annonces->of($filtres, $jour);

        return response()->json([
            'data' => array_map(fn (array $ligne): array => [...(new ListingResource($ligne['listing']))->resolve($request), 'leads' => $ligne['leads']], $page['items']),
            'meta' => [
                'page' => $filtres->page,
                'per_page' => $filtres->perPage,
                'total' => $page['total'],
                'last_page' => max(1, (int) ceil($page['total'] / $filtres->perPage)),
                'as_of' => $jour->toDateString(),
            ],
            'counts' => $page['counts'],
            'kpis' => $page['kpis'],
            'facets' => ['cities' => $page['cities']],
        ]);
    }
}
