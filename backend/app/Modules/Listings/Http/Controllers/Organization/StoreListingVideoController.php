<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\AddListingVideo;
use App\Modules\Listings\Http\Requests\UploadListingVideoRequest;
use App\Modules\Listings\Http\Resources\OrganizationVideoResource;
use App\Modules\Listings\Queries\OrganizationListings;
use Illuminate\Http\JsonResponse;

final class StoreListingVideoController
{
    public function __invoke(string $listing, UploadListingVideoRequest $request, OrganizationListings $annonces, AddListingVideo $ajouter): JsonResponse
    {
        $video = $ajouter->handle($annonces->get($listing), (string) $request->user()?->getAuthIdentifier(), $request->toData());

        return (new OrganizationVideoResource($video))->response()->setStatusCode(201);
    }
}
