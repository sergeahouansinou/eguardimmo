<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Queries\PublicVideos;
use Illuminate\Http\Response;

final class ShowVideoPosterController
{
    public function __invoke(string $ref, PublicVideos $videos): Response
    {
        $image = $videos->poster($ref);

        return new Response($image->content, 200, [
            'Content-Type' => $image->type,
            'Content-Length' => (string) strlen($image->content),
            'Content-Disposition' => 'inline',
            'X-Content-Type-Options' => 'nosniff',
            'Content-Security-Policy' => "default-src 'none'; sandbox",
            'Cache-Control' => 'public, max-age=300',
        ]);
    }
}
