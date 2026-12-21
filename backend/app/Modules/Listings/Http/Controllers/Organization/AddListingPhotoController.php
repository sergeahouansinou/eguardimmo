<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\AddListingPhoto;
use App\Modules\Listings\Http\Requests\UploadListingPhotoRequest;
use App\Modules\Listings\Http\Resources\ListingPhotoResource;
use App\Modules\Listings\Queries\OrganizationListings;
use Illuminate\Http\JsonResponse;

final class AddListingPhotoController
{
    public function __invoke(string $listing, UploadListingPhotoRequest $request, OrganizationListings $annonces, AddListingPhoto $ajouter): JsonResponse
    {
        $photo = $ajouter->handle($annonces->get($listing), (string) $request->photo()->getRealPath());

        return (new ListingPhotoResource($photo))->response()->setStatusCode(201);
    }
}
