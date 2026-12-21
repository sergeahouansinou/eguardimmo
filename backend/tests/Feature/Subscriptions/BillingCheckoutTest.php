<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Subscriptions\Enums\PlanVersionStatus;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Models\Plan;
use App\Modules\Subscriptions\Models\PlanPrice;
use App\Modules\Subscriptions\Models\PlanVersion;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;
use Tests\Feature\Banking\BankingContext as B;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Payments\StripeContext as S;
use Tests\Feature\Subscriptions\BillingContext as F;
use Tests\Feature\Subscriptions\QuotaContext as Q;

beforeEach(function (): void {
    Mail::fake();
    Carbon::setTestNow(Carbon::parse('2026-12-12 10:00:00', 'UTC'));
    Q::demarrer();
    $this->stripe = F::install();
    $this->org = Q::organisation();
    $this->url = "/api/v1/org/{$this->org->id}/subscription";
    $this->ouvrir = function (): void {
        $this->stripe->on('POST', '/v1/customers', S::fixture('Billing/customer'));
        $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty'));
        $this->stripe->on('POST', '/v1/prices', S::fixture('Billing/price'));
        $this->stripe->on('POST', '/v1/checkout/sessions', S::fixture('Billing/checkout_session'));
        F::sansDoublon($this->stripe);
    };
    $this->actingAs(L::titulaire($this->org));
    B::reauthentifier($this);
});

afterEach(function (): void {
    S::uninstall();
    Carbon::setTestNow();
});

it('ouvre le paiement Stripe intégré de la formule choisie sans changer l’abonnement avant le webhook', function (): void {
    ($this->ouvrir)();

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'year'])
        ->assertOk()
        ->assertHeader('Cache-Control', 'no-store, private')
        ->assertExactJson(['data' => ['provider' => 'stripe', 'publishable_key' => 'pk_test_eguardimmo', 'client_secret' => 'cs_test_a1b2c3_secret_fixture']]);

    $client = $this->stripe->calls('POST', '/v1/customers')[0];
    expect($client['params']['metadata'])->toBe(['organization_id' => $this->org->id])
        ->and($client['headers']['Idempotency-Key'])->toBe("eguardimmo-billing-customer-{$this->org->id}");

    $version = F::version('silver');
    expect($this->stripe->calls('GET', '/v1/prices')[0]['params']['lookup_keys'])->toBe(["eguardimmo-{$version}-eur-year"])
        ->and($this->stripe->calls('POST', '/v1/prices')[0]['params'])->toMatchArray([
            'currency' => 'eur', 'unit_amount' => 5800, 'recurring' => ['interval' => 'year'], 'tax_behavior' => 'exclusive',
            'lookup_key' => "eguardimmo-{$version}-eur-year", 'metadata' => ['plan_version_id' => $version, 'plan_code' => 'silver'],
        ]);

    expect($this->stripe->calls('POST', '/v1/checkout/sessions')[0]['params'])->toMatchArray([
        'mode' => 'subscription',
        'ui_mode' => 'embedded_page',
        'customer' => F::CUSTOMER,
        'billing_address_collection' => 'required',
        'tax_id_collection' => ['enabled' => true],
        'automatic_tax' => ['enabled' => true],
        'line_items' => [['price' => F::PRICE, 'quantity' => 1]],
        'client_reference_id' => $this->org->id,
        'subscription_data' => ['metadata' => ['organization_id' => $this->org->id]],
        'return_url' => 'https://agence.eguardimmo.test/compte/abonnement?session_id={CHECKOUT_SESSION_ID}',
    ]);

    $local = F::local($this->org);
    expect($local->status)->toBe(SubscriptionStatus::Trialing)
        ->and($local->provider_customer_id)->toBe(F::CUSTOMER)
        ->and($local->provider_subscription_id)->toBeNull();
});

it('réutilise le client et le prix Stripe déjà créés', function (): void {
    F::client($this->org);
    F::sansDoublon($this->stripe);
    $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty', ['data' => [S::fixture('Billing/price', ['unit_amount' => 490])]]));
    $this->stripe->on('POST', '/v1/checkout/sessions', S::fixture('Billing/checkout_session'));

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertOk();

    expect($this->stripe->calls('POST', '/v1/customers'))->toBeEmpty()
        ->and($this->stripe->calls('POST', '/v1/prices'))->toBeEmpty();
});

it('refuse un prix Stripe dont le montant diffère de la grille', function (): void {
    F::client($this->org);
    F::sansDoublon($this->stripe);
    $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty', ['data' => [S::fixture('Billing/price')]]));

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(502)->assertJsonPath('code', 'billing_provider_error');

    expect($this->stripe->calls('POST', '/v1/checkout/sessions'))->toBeEmpty();
});

it('expire les sessions de paiement restées ouvertes avant d’en ouvrir une nouvelle', function (): void {
    F::client($this->org);
    $ouverte = S::fixture('Billing/checkout_session_list_open')['data'][0]['id'];
    $this->stripe->on('GET', '/v1/checkout/sessions', S::fixture('Billing/checkout_session_list_open'));
    $this->stripe->on('POST', "/v1/checkout/sessions/{$ouverte}/expire", S::fixture('Billing/checkout_session_expired'));
    $this->stripe->on('GET', '/v1/subscriptions', S::fixture('Billing/subscription_list_empty'));
    $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty', ['data' => [S::fixture('Billing/price', ['unit_amount' => 490])]]));
    $this->stripe->on('POST', '/v1/checkout/sessions', S::fixture('Billing/checkout_session'));

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertOk();

    expect($this->stripe->calls('GET', '/v1/checkout/sessions')[0]['params'])->toMatchArray(['customer' => F::CUSTOMER, 'status' => 'open'])
        ->and($this->stripe->calls('POST', "/v1/checkout/sessions/{$ouverte}/expire"))->toHaveCount(1)
        ->and($this->stripe->calls('POST', '/v1/checkout/sessions'))->toHaveCount(1);
});

it('refuse un second paiement quand Stripe tient déjà un abonnement en cours pour le client', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', '/v1/checkout/sessions', S::fixture('Billing/checkout_session_list_open', ['data' => []]));
    $this->stripe->on('GET', '/v1/subscriptions', S::fixture('Billing/subscription_list_live'));

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'subscription_already_paid');

    expect($this->stripe->calls('GET', '/v1/subscriptions')[0]['params'])->toMatchArray(['customer' => F::CUSTOMER, 'status' => 'all'])
        ->and($this->stripe->calls('POST', '/v1/checkout/sessions'))->toBeEmpty();
});

it('ne propose ni ne vend une formule réservée', function (): void {
    $plan = Plan::query()->create(['code' => 'partenaire', 'name' => 'Partenaire']);
    $version = PlanVersion::query()->create(['plan_id' => $plan->id, 'version' => 1, 'status' => PlanVersionStatus::Draft, 'trial_days' => 0, 'public_signup' => false]);
    PlanPrice::query()->create(['plan_version_id' => $version->id, 'currency' => 'EUR', 'monthly_amount' => 100, 'yearly_amount' => 1000]);
    $version->forceFill(['status' => PlanVersionStatus::Published, 'published_at' => now()])->save();

    expect(collect($this->getJson("{$this->url}/plans")->assertOk()->json('data'))->pluck('code'))->not->toContain('partenaire');
    $this->postJson("{$this->url}/checkout", ['plan' => 'partenaire', 'interval' => 'month'])
        ->assertStatus(422)->assertJsonPath('code', 'plan_not_purchasable');

    expect($this->stripe->requests)->toBeEmpty();
});

it('refuse une URL de retour en http en production', function (): void {
    config(['subscriptions.billing.return_url' => 'http://agence.eguardimmo.test/compte/abonnement']);
    $this->withoutMiddleware(PreventRequestForgery::class);
    $this->app['env'] = 'production';

    try {
        $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
            ->assertStatus(503)->assertJsonPath('code', 'billing_unavailable');
    } finally {
        $this->app['env'] = 'testing';
    }

    expect($this->stripe->requests)->toBeEmpty();
});

it('rend 502 sans rien enregistrer quand Stripe refuse', function (): void {
    $this->stripe->on('POST', '/v1/customers', ['error' => ['type' => 'api_error', 'message' => 'panne']], 500);

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(502)->assertJsonPath('code', 'billing_provider_error');

    expect(F::local($this->org)->provider_customer_id)->toBeNull();
});

it('refuse une deuxième formule payante', function (): void {
    F::payant($this->org);

    $this->postJson("{$this->url}/checkout", ['plan' => 'gold', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'subscription_already_paid');

    expect($this->stripe->requests)->toBeEmpty();
});

it('refuse une devise non ouverte au paiement en ligne', function (): void {
    config(['subscriptions.billing.currencies' => ['CAD']]);

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'billing_currency_unsupported');

    expect($this->stripe->requests)->toBeEmpty();
});

it('refuse un abonnement tenu dans une autre devise que celle du siège', function (): void {
    config(['subscriptions.billing.currencies' => ['EUR', 'CAD']]);
    F::local($this->org)->forceFill(['currency' => 'CAD'])->save();

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'billing_currency_unsupported');
    $this->getJson("{$this->url}/plans")->assertOk()->assertJsonPath('meta.online_payment', false);

    expect($this->stripe->requests)->toBeEmpty();
});

it('rend 503 quand le paiement de l’abonnement n’est pas configuré', function (): void {
    config(['subscriptions.billing.gateway' => 'none']);

    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(503)->assertJsonPath('code', 'billing_unavailable');
});

it('refuse une formule gratuite, inconnue ou une périodicité invalide', function (): void {
    $this->postJson("{$this->url}/checkout", ['plan' => 'free', 'interval' => 'month'])->assertUnprocessable()->assertJsonPath('code', 'plan_not_purchasable');
    $this->postJson("{$this->url}/checkout", ['plan' => 'platinum', 'interval' => 'month'])->assertUnprocessable()->assertJsonPath('code', 'plan_not_purchasable');
    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'week'])->assertUnprocessable()->assertJsonValidationErrors('interval');
    $this->postJson("{$this->url}/checkout", ['plan' => 'Silver Gold', 'interval' => 'month'])->assertUnprocessable()->assertJsonValidationErrors('plan');

    expect($this->stripe->requests)->toBeEmpty();
});

it('réserve le paiement au titulaire et à l’administrateur, réauthentifiés', function (): void {
    $this->flushSession();
    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    foreach ([MemberRole::Manager, MemberRole::Accountant] as $role) {
        $membre = L::membre($this->org, $role);
        activerDeuxFacteurs($membre);
        $this->actingAs($membre);
        B::reauthentifier($this);
        $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertForbidden();
    }

    $sansDeuxFacteurs = L::membre($this->org, MemberRole::Admin);
    $this->actingAs($sansDeuxFacteurs);
    B::reauthentifier($this);
    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertForbidden();

    expect($this->stripe->requests)->toBeEmpty();
});

it('protège le paiement : 401 sans session, 404 pour une autre organisation', function (): void {
    $this->app['auth']->forgetGuards();
    $this->flushSession();
    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertUnauthorized();

    $this->actingAs(L::titulaire(Q::organisation()));
    B::reauthentifier($this);
    $this->postJson("{$this->url}/checkout", ['plan' => 'silver', 'interval' => 'month'])->assertNotFound();
    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'month'])->assertNotFound();
    $this->postJson("{$this->url}/resume")->assertNotFound();
    $this->postJson("{$this->url}/portal")->assertNotFound();

    expect($this->stripe->requests)->toBeEmpty();
});

it('liste les formules dans la devise de l’abonnement, hors taxes, pour tout membre', function (): void {
    $membre = L::membre($this->org, MemberRole::Manager);
    activerDeuxFacteurs($membre);

    $reponse = $this->actingAs($membre)->getJson("{$this->url}/plans")->assertOk();

    expect($reponse->json('meta'))->toBe(['currency' => 'EUR', 'online_payment' => true])
        ->and(array_column($reponse->json('data'), 'code'))->toBe(['free', 'silver', 'gold'])
        ->and($reponse->json('data.1.monthly'))->toBe(['amount' => 490, 'currency' => 'EUR'])
        ->and($reponse->json('data.2.yearly'))->toBe(['amount' => 11800, 'currency' => 'EUR'])
        ->and($reponse->json('data.1.tax_behavior'))->toBe('exclusive');

    config(['subscriptions.billing.gateway' => 'none']);
    $this->getJson("{$this->url}/plans")->assertOk()->assertJsonPath('meta.online_payment', false);
});

it('ouvre le paiement hébergé Stripe pour une application native', function (): void {
    $this->stripe->on('POST', '/v1/checkout/sessions', S::fixture('Billing/checkout_session_hosted'));
    ($this->ouvrir)();

    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'silver', 'interval' => 'year'])
        ->assertOk()
        ->assertHeader('Cache-Control', 'no-store, private')
        ->assertExactJson(['data' => ['url' => 'https://checkout.stripe.com/c/pay/cs_test_a0jmsFrCWq5awjPrqObIhsLJothpDdUpajZhNP9HNeEqcH0xXr9TtU4yc9']]);

    $params = $this->stripe->calls('POST', '/v1/checkout/sessions')[0]['params'];
    expect($params)->toMatchArray([
        'mode' => 'subscription',
        'ui_mode' => 'hosted_page',
        'customer' => F::CUSTOMER,
        'billing_address_collection' => 'required',
        'client_reference_id' => $this->org->id,
    ])
        ->and($params)->toHaveKeys(['success_url', 'cancel_url'])
        ->and($params)->not->toHaveKeys(['return_url', 'redirect_on_completion'])
        ->and($params['success_url'])->toContain('session_id={CHECKOUT_SESSION_ID}')
        ->and(F::local($this->org)->isPaid())->toBeFalse();
});

it('refuse une URL de paiement hébergé qui n’est pas en https', function (): void {
    $this->stripe->on('POST', '/v1/checkout/sessions', S::fixture('Billing/checkout_session_hosted', ['url' => 'http://checkout.example/pay']));
    ($this->ouvrir)();

    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'silver', 'interval' => 'month'])
        ->assertStatus(502)->assertJsonPath('code', 'billing_provider_error');
});

it('protège le paiement hébergé : preuve, rôle, abonnement déjà payé et autre organisation', function (): void {
    $this->flushSession();
    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'silver', 'interval' => 'month'])->assertForbidden()->assertJsonPath('code', 'reauthentication_required');

    $manager = L::membre($this->org, MemberRole::Manager);
    activerDeuxFacteurs($manager);
    $this->actingAs($manager);
    B::reauthentifier($this);
    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'silver', 'interval' => 'month'])->assertForbidden();

    $this->actingAs(L::titulaire(Q::organisation()));
    B::reauthentifier($this);
    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'silver', 'interval' => 'month'])->assertNotFound();

    $this->actingAs(L::titulaire($this->org));
    B::reauthentifier($this);
    F::payant($this->org);
    $this->postJson("{$this->url}/hosted-checkout", ['plan' => 'gold', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'subscription_already_paid');

    expect($this->stripe->requests)->toBeEmpty();
});
