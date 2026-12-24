<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Http\Resources\OrganizationVideoResource;
use App\Modules\Listings\Queries\OrganizationListings;
use App\Modules\Listings\Queries\OrganizationVideos;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListListingVideosController
{
    public function __invoke(string $listing, OrganizationListings $annonces, OrganizationVideos $videos): AnonymousResourceCollection
    {
        return OrganizationVideoResource::collection($videos->forListing($annonces->get($listing)->id));
    }
}
