<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Resources\OwnReviewResource;
use App\Modules\Listings\Queries\ListingReviews;
use Illuminate\Http\Request;

final class ShowMyReviewController
{
    public function __invoke(string $ref, Request $request, ListingReviews $avis): OwnReviewResource
    {
        return new OwnReviewResource($avis->mine((string) $request->user()?->getAuthIdentifier(), $ref));
    }
}
