<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Http\Support\VideoStreamResponse;
use App\Modules\Listings\Queries\PublicVideos;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\StreamedResponse;

final class StreamVideoController
{
    public function __invoke(string $ref, Request $request, PublicVideos $videos): StreamedResponse
    {
        return VideoStreamResponse::make($videos->file($ref), $request->header('Range'));
    }
}
