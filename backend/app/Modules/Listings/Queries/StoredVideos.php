<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Models\ListingVideo;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Support\LazyCollection;

final readonly class StoredVideos
{
    /**
     * @return LazyCollection<int, ListingVideo>
     */
    public function all(): LazyCollection
    {
        return AcrossOrganizations::query(ListingVideo::class)->lazyById(100);
    }
}
