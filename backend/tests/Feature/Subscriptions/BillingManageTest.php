<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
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
    $this->chemin = '/v1/subscriptions/'.F::SUBSCRIPTION;
    $this->actingAs(L::titulaire($this->org));
    B::reauthentifier($this);
});

afterEach(function (): void {
    S::uninstall();
    Carbon::setTestNow();
});

it('change de formule immédiatement avec prorata, sans valider un paiement incomplet', function (): void {
    F::payant($this->org);
    $gold = F::version('gold');
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, F::version('silver')));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $gold));
    $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty'));
    $this->stripe->on('POST', '/v1/prices', S::fixture('Billing/price', ['id' => 'price_1UleYXP8RUGP7jqXl3Bmnzep']));
    $this->stripe->on('POST', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $gold));

    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'year'])
        ->assertOk()
        ->assertJsonPath('data.plan.code', 'gold')
        ->assertJsonPath('data.billing_interval', 'year')
        ->assertJsonPath('data.status', 'active')
        ->assertJsonPath('data.paid', true);

    expect($this->stripe->calls('POST', $this->chemin)[0]['params'])->toMatchArray([
        'items' => [['id' => F::ITEM, 'price' => 'price_1UleYXP8RUGP7jqXl3Bmnzep']],
        'proration_behavior' => 'always_invoice',
        'payment_behavior' => 'pending_if_incomplete',
        'cancel_at_period_end' => 'false',
    ])->and($this->stripe->calls('POST', '/v1/prices')[0]['params']['unit_amount'])->toBe(11800);

    $local = F::local($this->org);
    expect($local->plan_version_id)->toBe($gold)->and($local->billing_interval)->toBe(BillingInterval::Year);
});

it('lève la résiliation programmée dans le même appel que le changement de formule', function (): void {
    F::payant($this->org, statut: SubscriptionStatus::Cancelling);
    $silver = F::version('silver');
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_cancelling', $this->org->id, $silver));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $silver));
    $this->stripe->on('POST', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $silver));
    $this->stripe->on('GET', '/v1/prices', S::fixture('Billing/price_list_empty', ['data' => [S::fixture('Billing/price', ['unit_amount' => 5800])]]));

    $this->postJson("{$this->url}/change", ['plan' => 'silver', 'interval' => 'year'])->assertOk()->assertJsonPath('data.status', 'active');

    $appels = $this->stripe->calls('POST', $this->chemin);
    expect($appels)->toHaveCount(1)
        ->and($appels[0]['params'])->toMatchArray(['items' => [['id' => F::ITEM, 'price' => F::PRICE]], 'cancel_at_period_end' => 'false']);
});

it('refuse de changer de formule dans une devise fermée au paiement en ligne', function (): void {
    F::payant($this->org);
    config(['subscriptions.billing.currencies' => ['CAD']]);

    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'month'])
        ->assertStatus(409)->assertJsonPath('code', 'billing_currency_unsupported');

    expect($this->stripe->requests)->toBeEmpty();
});

it('refuse de changer ou résilier sans formule payante', function (): void {
    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'month'])->assertStatus(409)->assertJsonPath('code', 'subscription_not_paid');
    $this->postJson("{$this->url}/cancel")->assertStatus(409)->assertJsonPath('code', 'subscription_not_paid');
    $this->postJson("{$this->url}/resume")->assertStatus(409)->assertJsonPath('code', 'subscription_not_paid');
    $this->postJson("{$this->url}/portal")->assertStatus(409)->assertJsonPath('code', 'subscription_not_paid');

    F::payant($this->org, statut: SubscriptionStatus::PastDue);
    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'month'])->assertStatus(409);

    expect($this->stripe->requests)->toBeEmpty();
});

it('résilie à la fin de la période payée puis reprend le renouvellement', function (): void {
    F::payant($this->org);
    $silver = F::version('silver');
    $this->stripe->on('POST', $this->chemin, F::subscription('subscription_cancelling', $this->org->id, $silver));
    $this->stripe->on('POST', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $silver));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_cancelling', $this->org->id, $silver));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_yearly', $this->org->id, $silver));

    $this->postJson("{$this->url}/cancel")->assertOk()->assertJsonPath('data.status', 'cancelling')->assertJsonPath('data.cancel_at_period_end', true);
    $this->postJson("{$this->url}/cancel")->assertStatus(409);
    $this->postJson("{$this->url}/resume")->assertOk()->assertJsonPath('data.status', 'active')->assertJsonPath('data.cancel_at_period_end', false);

    $appels = $this->stripe->calls('POST', $this->chemin);
    expect($appels)->toHaveCount(2)
        ->and($appels[0]['params']['cancel_at_period_end'])->toBe('true')
        ->and($appels[1]['params']['cancel_at_period_end'])->toBe('false');
});

it('liste les factures émises par Stripe, avec la TVA et le PDF', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', '/v1/invoices', S::fixture('Billing/invoice_list'));

    $reponse = $this->getJson("{$this->url}/invoices")->assertOk();

    expect($reponse->json('data.0'))->toMatchArray([
        'number' => 'D3AB57CB-0006',
        'total' => ['amount' => 44100, 'currency' => 'EUR'],
        'tax' => ['amount' => 0, 'currency' => 'EUR'],
        'status' => 'paid',
    ])->and($reponse->json('data.0.pdf_url'))->toStartWith('https://pay.stripe.com/invoice/')
        ->and($reponse->json('data'))->toHaveCount(2)
        ->and($this->stripe->calls('GET', '/v1/invoices')[0]['params']['customer'])->toBe(F::CUSTOMER);
});

it('rend une liste vide sans client Stripe', function (): void {
    $this->getJson("{$this->url}/invoices")->assertOk()->assertExactJson(['data' => []]);

    expect($this->stripe->requests)->toBeEmpty();
});

it('ouvre le portail client Stripe pour gérer le moyen de paiement', function (): void {
    F::client($this->org);
    $this->stripe->on('POST', '/v1/billing_portal/sessions', S::fixture('Billing/portal_session'));

    $this->postJson("{$this->url}/portal")->assertOk()->assertHeader('Cache-Control', 'no-store, private')
        ->assertExactJson(['data' => ['url' => 'https://billing.stripe.com/p/session/test_fixture']]);

    expect($this->stripe->calls('POST', '/v1/billing_portal/sessions')[0]['params'])
        ->toBe(['customer' => F::CUSTOMER, 'return_url' => 'https://agence.eguardimmo.test/compte/abonnement']);
});

it('réserve factures et gestion au titulaire et à l’administrateur', function (): void {
    F::payant($this->org);
    $membre = L::membre($this->org, MemberRole::Manager);
    activerDeuxFacteurs($membre);
    $this->actingAs($membre);
    B::reauthentifier($this);

    $this->getJson("{$this->url}/invoices")->assertForbidden();
    $this->postJson("{$this->url}/cancel")->assertForbidden();
    $this->postJson("{$this->url}/portal")->assertForbidden();
    $this->postJson("{$this->url}/change", ['plan' => 'gold', 'interval' => 'month'])->assertForbidden();

    $this->actingAs(L::titulaire(Q::organisation()));
    B::reauthentifier($this);
    $this->postJson("{$this->url}/cancel")->assertNotFound();
    $this->getJson("{$this->url}/invoices")->assertNotFound();

    expect($this->stripe->requests)->toBeEmpty();
});

it('expose la périodicité et l’état payant dans l’abonnement', function (): void {
    F::payant($this->org);

    $this->getJson($this->url)->assertOk()->assertJsonPath('data.paid', true)->assertJsonPath('data.billing_interval', 'month')
        ->assertJsonPath('data.currency', 'EUR')->assertJsonPath('data.cancel_at_period_end', false);
});
