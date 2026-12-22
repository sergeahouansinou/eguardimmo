<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Organization;

use App\Modules\Listings\Actions\RemoveListingVideo;
use App\Modules\Listings\Queries\OrganizationVideos;
use Illuminate\Http\Response;

final class RemoveListingVideoController
{
    public function __invoke(string $video, OrganizationVideos $videos, RemoveListingVideo $retirer): Response
    {
        $retirer->handle($videos->get($video));

        return response()->noContent();
    }
}
