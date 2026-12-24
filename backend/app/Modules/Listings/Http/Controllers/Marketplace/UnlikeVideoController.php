<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\SetVideoReaction;
use App\Modules\Listings\Enums\VideoReaction;
use App\Modules\Listings\Http\Resources\VideoReactionResource;
use Illuminate\Http\Request;

final class UnlikeVideoController
{
    public function __invoke(string $ref, Request $request, SetVideoReaction $reagir): VideoReactionResource
    {
        return new VideoReactionResource($reagir->handle((string) $request->user()?->getAuthIdentifier(), $ref, VideoReaction::Like, false));
    }
}
