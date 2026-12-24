<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\ShareVideo;
use App\Modules\Listings\Http\Resources\VideoShareResource;
use Illuminate\Http\Request;

final class ShareVideoController
{
    public function __invoke(string $ref, Request $request, ShareVideo $partager): VideoShareResource
    {
        return new VideoShareResource($partager->handle((string) $request->user()?->getAuthIdentifier(), $ref));
    }
}
