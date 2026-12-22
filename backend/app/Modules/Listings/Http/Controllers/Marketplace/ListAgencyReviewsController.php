<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListReviewsRequest;
use App\Modules\Listings\Http\Resources\ReviewResource;
use App\Modules\Listings\Queries\AgencyReviews;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListAgencyReviewsController
{
    public function __invoke(string $ref, ListReviewsRequest $request, AgencyReviews $avis): AnonymousResourceCollection
    {
        $page = $avis->page($ref, $request->filters());

        return ReviewResource::collection($page->items)->additional(['meta' => [
            'next_cursor' => $page->nextCursor,
            'summary' => [
                'average' => $page->summary->average,
                'count' => $page->summary->count,
                'distribution' => $page->summary->distribution,
            ],
        ]]);
    }
}
