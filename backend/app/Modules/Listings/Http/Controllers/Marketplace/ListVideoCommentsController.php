<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListVideoCommentsRequest;
use App\Modules\Listings\Http\Resources\VideoCommentResource;
use App\Modules\Listings\Http\Support\OptionalUser;
use App\Modules\Listings\Queries\VideoComments;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListVideoCommentsController
{
    public function __invoke(string $ref, ListVideoCommentsRequest $request, VideoComments $commentaires): AnonymousResourceCollection
    {
        $page = $commentaires->page(OptionalUser::id($request), $ref, $request->limit(), $request->cursor());

        return VideoCommentResource::collection($page->items)->additional([
            'meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor, 'total' => $page->total],
            'total' => $page->total,
        ]);
    }
}
