<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions;

use App\Modules\Subscriptions\Console\EndTrialsCommand;
use App\Modules\Subscriptions\Console\SeedPlansCommand;
use App\Modules\Subscriptions\Console\VerifySubscriptionsCommand;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Gateways\StripeBillingGateway;
use App\Modules\Subscriptions\Gateways\UnavailableBillingGateway;
use App\Modules\Subscriptions\Http\Middleware\RequireEntitlement;
use App\Modules\Subscriptions\Models\OrganizationEntitlementOverride;
use App\Modules\Subscriptions\Models\Plan;
use App\Modules\Subscriptions\Models\PlanEntitlement;
use App\Modules\Subscriptions\Models\PlanPrice;
use App\Modules\Subscriptions\Models\PlanVersion;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\ReminderTargets;
use App\Modules\Subscriptions\Support\SubscriptionApprovalHandlers;
use App\Shared\Approval\ApprovalHandlers;
use App\Shared\Http\RateLimitIp;
use App\Shared\Reminders\ReminderRegistry;
use App\Shared\Reminders\ReminderWindow;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Database\Eloquent\Relations\Relation;
use Illuminate\Http\Request;
use Illuminate\Routing\Router;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;
use Stripe\StripeClient;

final class SubscriptionsServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(BillingGateway::class, fn (): BillingGateway => match ((string) config('subscriptions.billing.gateway')) {
            'stripe' => new StripeBillingGateway(
                new StripeClient(['api_key' => (string) config('subscriptions.billing.providers.stripe.secret_key'), 'max_network_retries' => 2]),
                (string) config('subscriptions.billing.providers.stripe.publishable_key'),
                (string) config('subscriptions.billing.providers.stripe.webhook_secret'),
                (string) config('subscriptions.billing.providers.stripe.tax_code'),
                (string) config('subscriptions.billing.providers.stripe.portal_configuration'),
            ),
            default => new UnavailableBillingGateway,
        });
    }

    public function boot(): void
    {
        RateLimiter::for('billing-webhook', fn (Request $request): Limit => Limit::perMinute(600)->by('billing-webhook:'.RateLimitIp::of($request)));

        Relation::enforceMorphMap([
            'plan' => Plan::class,
            'plan_version' => PlanVersion::class,
            'plan_price' => PlanPrice::class,
            'plan_entitlement' => PlanEntitlement::class,
            'subscription' => Subscription::class,
            'organization_entitlement_override' => OrganizationEntitlementOverride::class,
        ]);

        /** @var Router $routeur */
        $routeur = $this->app->make(Router::class);
        $routeur->aliasMiddleware('entitled', RequireEntitlement::class);

        $this->app->make(SubscriptionApprovalHandlers::class)->register($this->app->make(ApprovalHandlers::class));
        $this->app->make(ReminderRegistry::class)->register(
            'trial_ending',
            fn (ReminderWindow $fenetre): iterable => $this->app->make(ReminderTargets::class)->endingTrials($fenetre),
        );

        if ($this->app->runningInConsole()) {
            $this->commands([SeedPlansCommand::class, EndTrialsCommand::class, VerifySubscriptionsCommand::class]);
        }
    }
}
