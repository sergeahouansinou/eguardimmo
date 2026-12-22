<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Resources\VideoResource;
use App\Modules\Listings\Http\Support\OptionalUser;
use App\Modules\Listings\Queries\PublicVideos;
use Illuminate\Http\Request;

final class ShowVideoController
{
    public function __invoke(string $ref, Request $request, PublicVideos $videos): VideoResource
    {
        return new VideoResource($videos->one(OptionalUser::id($request), $ref));
    }
}
