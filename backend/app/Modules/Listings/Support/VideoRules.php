<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

final class VideoRules
{
    public const string DISK = 'listing_videos';

    public const int MAX_PER_LISTING = 3;

    public const int MAX_BYTES = 50 * 1024 * 1024;

    public const int MAX_SECONDS = 120;

    public const int CAPTION_MAX = 500;

    public const int COMMENT_MAX = 500;

    public const int DETAILS_MAX = 500;

    public const int FEED_PER_PAGE = 5;

    public const int FEED_PER_PAGE_MAX = 10;

    public const int COMMENTS_PER_PAGE = 20;

    public const int COMMENTS_PER_PAGE_MAX = 50;

    public const int CHUNK_BYTES = 4 * 1024 * 1024;

    public const array TYPES = ['video/mp4', 'video/webm', 'video/quicktime'];

    public const array POSTER_TYPES = ['image/jpeg', 'image/png', 'image/webp'];

    public static function streamUrl(string $ref): string
    {
        return route('listings.videos.stream', ['ref' => $ref]);
    }

    public static function posterUrl(string $ref): string
    {
        return route('listings.videos.poster', ['ref' => $ref]);
    }

    public static function shareUrl(string $ref): string
    {
        $base = config('marketplace.sebook_public_url');

        return is_string($base) && $base !== '' ? rtrim($base, '/').'/videos/'.$ref : route('listings.videos.show', ['ref' => $ref]);
    }
}
