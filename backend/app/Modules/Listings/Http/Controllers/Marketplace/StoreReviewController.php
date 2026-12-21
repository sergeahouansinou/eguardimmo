<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\SubmitReview;
use App\Modules\Listings\Http\Requests\StoreReviewRequest;
use App\Modules\Listings\Http\Resources\OwnReviewResource;
use Illuminate\Http\JsonResponse;

final class StoreReviewController
{
    public function __invoke(string $ref, StoreReviewRequest $request, SubmitReview $deposer): JsonResponse
    {
        $avis = $deposer->handle((string) $request->user()?->getAuthIdentifier(), $ref, $request->toData());

        return (new OwnReviewResource($avis))->response()->setStatusCode(201);
    }
}
