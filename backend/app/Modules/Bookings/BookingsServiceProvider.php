<?php

declare(strict_types=1);

namespace App\Modules\Bookings;

use App\Modules\Bookings\Console\SweepBookingsCommand;
use App\Modules\Bookings\Models\Booking;
use App\Modules\Bookings\Queries\CompletedStays;
use App\Modules\Listings\PublicApi\StayVerifier;
use App\Shared\Http\RateLimitIp;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

final class BookingsServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(StayVerifier::class, CompletedStays::class);
    }

    public function boot(): void
    {
        Relation::enforceMorphMap(['booking' => Booking::class]);

        // Clé = IP vue par Laravel (proxies de confiance seulement), jamais un en-tête du client.
        RateLimiter::for('marketplace-availability', fn (Request $request): Limit => Limit::perMinute(60)->by('marketplace-availability:'.RateLimitIp::of($request)));
        RateLimiter::for('marketplace-quote', fn (Request $request): Limit => Limit::perMinute(30)->by('marketplace-quote:'.RateLimitIp::of($request)));

        RateLimiter::for('marketplace-bookings-create', fn (Request $request): Limit => Limit::perHour(10)->by('marketplace-bookings-create:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));

        // Écritures de l'agence (devis, création, annulation, encaissement) : par membre, 120 par heure.
        RateLimiter::for('bookings-org-write', fn (Request $request): Limit => Limit::perHour(120)->by('bookings-org-write:'.($request->user()?->getAuthIdentifier() ?? RateLimitIp::of($request))));

        if ($this->app->runningInConsole()) {
            $this->commands([SweepBookingsCommand::class]);
        }
    }
}
