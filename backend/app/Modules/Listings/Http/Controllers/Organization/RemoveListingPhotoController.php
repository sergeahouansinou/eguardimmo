<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\RemoveListingPhoto;
use App\Modules\Listings\Queries\ListingPhotos;
use App\Modules\Listings\Queries\OrganizationListings;
use Illuminate\Http\Response;

final class RemoveListingPhotoController
{
    public function __invoke(string $listing, string $photo, OrganizationListings $annonces, ListingPhotos $photos, RemoveListingPhoto $retirer): Response
    {
        $annonce = $annonces->get($listing);
        $retirer->handle($annonce, $photos->find($annonce, $photo));

        return response()->noContent();
    }
}
