<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use App\Modules\Listings\Models\ListingVideo;
use App\Shared\Http\RateLimitIp;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\Facades\Route;

/**
 * Câblage des vidéos d'annonce, appelé par le fournisseur du module : routes montées comme celles de routes.php (préfixe /api/v1, groupe `api`), limiteurs et morph map.
 */
final class VideoBootstrap
{
    public static function register(): void
    {
        Relation::enforceMorphMap(['listing_video' => ListingVideo::class]);

        RateLimiter::for('marketplace-videos', fn (Request $request): Limit => Limit::perMinute(120)->by('marketplace-videos:'.self::key($request)));
        RateLimiter::for('marketplace-video-stream', fn (Request $request): Limit => Limit::perMinute(600)->by('marketplace-video-stream:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-video-interactions', fn (Request $request): Limit => Limit::perMinute(120)->by('marketplace-video-interactions:'.self::key($request)));
        RateLimiter::for('marketplace-video-comments', fn (Request $request): array => [
            Limit::perMinute(10)->by('marketplace-video-comments-minute:'.self::key($request)),
            Limit::perHour(120)->by('marketplace-video-comments-hour:'.self::key($request)),
        ]);
        RateLimiter::for('marketplace-video-report', fn (Request $request): Limit => Limit::perHour(10)->by('marketplace-video-report:'.self::key($request)));
        RateLimiter::for('listings-video-upload', fn (Request $request): Limit => Limit::perHour(20)->by('listings-video-upload:'.self::key($request)));

        if (! app()->routesAreCached()) {
            Route::middleware('api')->prefix('api/v1')->group(__DIR__.'/../Http/videos_routes.php');
        }
    }

    private static function key(Request $request): string
    {
        return (string) ($request->user()?->getAuthIdentifier() ?? $request->user('sanctum')?->getAuthIdentifier() ?? RateLimitIp::of($request));
    }
}
