<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Requests\ListVideosRequest;
use App\Modules\Listings\Http\Resources\VideoResource;
use App\Modules\Listings\Http\Support\OptionalUser;
use App\Modules\Listings\Queries\PublicVideos;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListVideosController
{
    public function __invoke(ListVideosRequest $request, PublicVideos $videos): AnonymousResourceCollection
    {
        $page = $videos->feed(OptionalUser::id($request), $request->limit(), $request->cursor());

        return VideoResource::collection($page->items)->additional(['meta' => ['has_more' => $page->hasMore, 'next_cursor' => $page->nextCursor]]);
    }
}
