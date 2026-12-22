<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Resources\AgencyZoneResource;
use App\Modules\Listings\Queries\PublicAgencies;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAgencyZonesController
{
    public function __invoke(PublicAgencies $agences): AnonymousResourceCollection
    {
        return AgencyZoneResource::collection($agences->zones());
    }
}
