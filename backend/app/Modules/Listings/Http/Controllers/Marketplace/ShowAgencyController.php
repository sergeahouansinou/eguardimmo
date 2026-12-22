<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Resources\AgencyResource;
use App\Modules\Listings\Queries\PublicAgencies;

final class ShowAgencyController
{
    public function __invoke(string $ref, PublicAgencies $agences): AgencyResource
    {
        return new AgencyResource($agences->show($ref));
    }
}
