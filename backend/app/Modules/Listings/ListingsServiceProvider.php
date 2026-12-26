<?php

declare(strict_types=1);

namespace App\Modules\Listings;

use App\Modules\Listings\Console\ScrubVideosCommand;
use App\Modules\Listings\Http\Middleware\EnsureTraveler;
use App\Modules\Listings\Legacy\ImportListings;
use App\Modules\Listings\Models\AgencyReport;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingFavorite;
use App\Modules\Listings\Models\ListingLead;
use App\Modules\Listings\Models\ListingPhoto;
use App\Modules\Listings\Models\ListingReport;
use App\Modules\Listings\Models\ListingReview;
use App\Modules\Listings\Queries\ReminderTargets;
use App\Modules\Listings\Support\VideoBootstrap;
use App\Shared\Http\RateLimitIp;
use App\Shared\Http\SebookRelay;
use App\Shared\Legacy\LegacyImport;
use App\Shared\Legacy\LegacyImportRegistry;
use App\Shared\Reminders\ReminderRegistry;
use App\Shared\Reminders\ReminderWindow;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Routing\Router;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

final class ListingsServiceProvider extends ServiceProvider
{
    public function boot(): void
    {
        $this->app->make(Router::class)->aliasMiddleware('marketplace.traveler', EnsureTraveler::class);
        VideoBootstrap::register();

        if ($this->app->runningInConsole()) {
            $this->commands([ScrubVideosCommand::class]);
        }

        Relation::enforceMorphMap([
            'listing' => Listing::class,
            'listing_favorite' => ListingFavorite::class,
            'listing_lead' => ListingLead::class,
            'listing_review' => ListingReview::class,
            'listing_report' => ListingReport::class,
            'agency_report' => AgencyReport::class,
            'listing_photo' => ListingPhoto::class,
        ]);

        $this->app->make(LegacyImportRegistry::class)->register('listings', 990, fn (LegacyImport $import) => $this->app->make(ImportListings::class)->handle($import), true);

        $rappels = $this->app->make(ReminderRegistry::class);
        $rappels->register('listing_missing', fn (ReminderWindow $fenetre): iterable => $this->app->make(ReminderTargets::class)->organizationsWithoutListing($fenetre));
        $rappels->register('listing_draft', fn (ReminderWindow $fenetre): iterable => $this->app->make(ReminderTargets::class)->drafts($fenetre));
        $rappels->register('lead_unanswered', fn (ReminderWindow $fenetre): iterable => $this->app->make(ReminderTargets::class)->unansweredLeads($fenetre));

        // Clé = IP vue par Laravel (proxies de confiance seulement), jamais un en-tête du client ; seule exception, le relais de SeBook sous sa clé.
        RateLimiter::for('marketplace-listings', fn (Request $request): Limit => SebookRelay::limite($request) ?? Limit::perMinute(60)->by('marketplace-listings:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-map', fn (Request $request): Limit => Limit::perMinute(30)->by('marketplace-map:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-agencies', fn (Request $request): Limit => Limit::perMinute(60)->by('marketplace-agencies:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-favorites', fn (Request $request): Limit => Limit::perMinute(60)->by('marketplace-favorites:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
        RateLimiter::for('marketplace-photos', fn (Request $request): Limit => Limit::perMinute(300)->by('marketplace-photos:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-reviews', fn (Request $request): Limit => Limit::perMinute(60)->by('marketplace-reviews:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
        RateLimiter::for('marketplace-review-submit', fn (Request $request): Limit => Limit::perHour(10)->by('marketplace-review-submit:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
        RateLimiter::for('marketplace-report-submit', fn (Request $request): Limit => Limit::perHour(10)->by('marketplace-report-submit:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
        RateLimiter::for('marketplace-visit-history', fn (Request $request): Limit => Limit::perMinute(60)->by('marketplace-visit-history:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
        RateLimiter::for('marketplace-visit-requests', fn (Request $request): Limit => Limit::perHour(5)->by('marketplace-visit-requests:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));
    }
}
