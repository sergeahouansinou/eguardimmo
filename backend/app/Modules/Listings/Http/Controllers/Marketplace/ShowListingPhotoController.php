<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Queries\PublicListingPhotos;
use Illuminate\Http\Response;

final class ShowListingPhotoController
{
    public function __invoke(string $ref, string $photo, PublicListingPhotos $photos): Response
    {
        $image = $photos->file($ref, $photo);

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
