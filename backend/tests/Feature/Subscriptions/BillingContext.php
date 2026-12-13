<?php

declare(strict_types=1);

namespace Tests\Feature\Subscriptions;

use App\Modules\Organizations\Models\Organization;
use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\Plans;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Tests\Feature\Payments\StripeContext as S;

/**
 * Réponses réelles de Stripe en mode test (tests/Fixtures/Stripe/Billing), seules les références à nos identifiants sont remplacées.
 */
final class BillingContext
{
    public const string CUSTOMER = 'cus_VnF2toiqqWM13n';

    public const string SUBSCRIPTION = 'sub_1UleYUP8RUGP7jqXvl56w09x';

    public const string ITEM = 'si_VnF26SCt3VZMur';

    public const string PRICE = 'price_1UleYRP8RUGP7jqX78KObsmo';

    public const int PERIOD_START = 1797036774;

    public static function install(): S
    {
        $stripe = S::install();
        config([
            'subscriptions.billing.gateway' => 'stripe',
            'subscriptions.billing.currencies' => ['EUR'],
            'subscriptions.billing.return_url' => 'https://agence.eguardimmo.test/compte/abonnement',
            'subscriptions.billing.providers.stripe.secret_key' => 'sk_test_factice',
            'subscriptions.billing.providers.stripe.publishable_key' => 'pk_test_eguardimmo',
            'subscriptions.billing.providers.stripe.webhook_secret' => S::SECRET,
        ]);

        return $stripe;
    }

    public static function sansDoublon(S $stripe): void
    {
        $stripe->on('GET', '/v1/checkout/sessions', S::fixture('Billing/checkout_session_list_open', ['data' => []]));
        $stripe->on('GET', '/v1/subscriptions', S::fixture('Billing/subscription_list_empty'));
    }

    public static function version(string $plan): string
    {
        return app(Plans::class)->latestPublished($plan)->id ?? throw new \RuntimeException("Plan {$plan} absent");
    }

    /**
     * @param  array<string, mixed>  $remplacements
     * @return array<string, mixed>
     */
    public static function subscription(string $nom, string $organisation, string $version, array $remplacements = []): array
    {
        $objet = S::fixture("Billing/{$nom}", $remplacements);
        $objet['metadata']['organization_id'] = $organisation;
        $objet['items']['data'][0]['price']['metadata']['plan_version_id'] = $version;

        return $objet;
    }

    public static function local(Organization $organisation): Subscription
    {
        return AcrossOrganizations::query(Subscription::class)->where('organization_id', $organisation->id)->firstOrFail();
    }

    public static function client(Organization $organisation): void
    {
        self::local($organisation)->forceFill(['billing_provider' => 'stripe', 'provider_customer_id' => self::CUSTOMER])->save();
    }

    public static function payant(Organization $organisation, string $plan = 'silver', SubscriptionStatus $statut = SubscriptionStatus::Active): void
    {
        self::local($organisation)->forceFill([
            'status' => $statut,
            'plan_version_id' => self::version($plan),
            'trial_ends_at' => null,
            'billing_interval' => BillingInterval::Month,
            'cancel_at_period_end' => $statut === SubscriptionStatus::Cancelling,
            'billing_provider' => 'stripe',
            'provider_customer_id' => self::CUSTOMER,
            'provider_subscription_id' => self::SUBSCRIPTION,
            'current_period_start' => CarbonImmutable::createFromTimestampUTC(self::PERIOD_START),
        ])->save();
    }

    /**
     * @param  array<string, mixed>  $objet
     */
    public static function event(string $type, array $objet): string
    {
        return (string) json_encode(S::event($type, $objet, null));
    }

    public static function webhook(object $test, string $corps, ?string $signature = null): mixed
    {
        return $test->call('POST', '/api/v1/webhooks/billing/stripe', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_STRIPE_SIGNATURE' => $signature ?? S::signature($corps),
        ], $corps);
    }
}
