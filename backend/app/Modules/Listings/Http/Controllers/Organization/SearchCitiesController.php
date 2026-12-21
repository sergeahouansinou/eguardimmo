<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Http\Requests\SearchCitiesRequest;
use App\Modules\Listings\Http\Resources\CityResource;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class SearchCitiesController
{
    public function __invoke(SearchCitiesRequest $request, CityDirectory $villes): AnonymousResourceCollection
    {
        return CityResource::collection($villes->search($request->term(), SearchCitiesRequest::LIMITE));
    }
}
