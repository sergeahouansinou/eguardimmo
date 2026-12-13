<?php

declare(strict_types=1);

use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Models\BillingProviderEvent;
use App\Shared\Audit\AuditLog;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Mail;
use Tests\Feature\Payments\StripeContext as S;
use Tests\Feature\Subscriptions\BillingContext as F;
use Tests\Feature\Subscriptions\QuotaContext as Q;

beforeEach(function (): void {
    Mail::fake();
    Carbon::setTestNow(Carbon::parse('2026-12-12 10:00:00', 'UTC'));
    Q::demarrer();
    $this->stripe = F::install();
    $this->org = Q::organisation();
    $this->chemin = '/v1/subscriptions/'.F::SUBSCRIPTION;
    $this->session = fn (?string $organisation = null): array => S::fixture('Billing/checkout_session', [
        'status' => 'complete', 'client_secret' => null, 'subscription' => F::SUBSCRIPTION, 'client_reference_id' => $organisation ?? $this->org->id,
    ]);
});

afterEach(function (): void {
    S::uninstall();
    Carbon::setTestNow();
});

it('active la formule payée à la fin du paiement, d’après l’abonnement relu chez Stripe', function (): void {
    F::client($this->org);
    $silver = F::version('silver');
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, $silver));

    F::webhook($this, F::event('checkout.session.completed', ($this->session)()))->assertOk()->assertExactJson(['received' => true]);

    $local = F::local($this->org);
    expect($local->status)->toBe(SubscriptionStatus::Active)
        ->and($local->plan_version_id)->toBe($silver)
        ->and($local->billing_interval)->toBe(BillingInterval::Month)
        ->and($local->trial_ends_at)->toBeNull()
        ->and($local->provider_subscription_id)->toBe(F::SUBSCRIPTION)
        ->and($local->current_period_start?->getTimestamp())->toBe(F::PERIOD_START)
        ->and($local->current_period_end?->getTimestamp())->toBe(1799715174)
        ->and($local->isPaid())->toBeTrue()
        ->and(AuditLog::query()->where('action', 'subscriptions.billing.synced')->count())->toBe(1);
});

it('traite une seule fois un événement rejoué', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, F::version('silver')));
    $corps = F::event('checkout.session.completed', ($this->session)());

    F::webhook($this, $corps)->assertOk();
    F::webhook($this, $corps)->assertOk();

    expect($this->stripe->calls('GET', $this->chemin))->toHaveCount(2)
        ->and(BillingProviderEvent::query()->whereNotNull('processed_at')->count())->toBe(1);
});

it('refuse une notification mal signée sans rien enregistrer', function (): void {
    $corps = F::event('checkout.session.completed', ($this->session)());

    F::webhook($this, $corps, S::signature($corps, 'whsec_autre'))->assertStatus(400)->assertJsonPath('code', 'billing_webhook_signature_invalid');
    F::webhook($this, $corps, '')->assertStatus(400);

    expect(BillingProviderEvent::query()->count())->toBe(0)->and($this->stripe->requests)->toBeEmpty();
});

it('ignore un abonnement rattaché à une autre organisation que celle du client', function (): void {
    F::client($this->org);
    $autre = Q::organisation();
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $autre->id, F::version('silver')));

    F::webhook($this, F::event('customer.subscription.updated', F::subscription('subscription', $autre->id, F::version('silver'))))->assertOk();

    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::Trialing)
        ->and(F::local($autre)->status)->toBe(SubscriptionStatus::Trialing);
});

it('ignore une session de paiement qui désigne une autre organisation', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, F::version('silver')));

    F::webhook($this, F::event('checkout.session.completed', ($this->session)(Q::organisation()->id)))->assertOk();

    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::Trialing);
});

it('ignore un prix qui ne correspond à aucune version de formule', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, '019a0000-0000-7000-8000-0000000000ff'));

    F::webhook($this, F::event('checkout.session.completed', ($this->session)()))->assertOk();

    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::Trialing);
});

it('signale un impayé, une résiliation programmée puis revient au plan Gratuit à la fin', function (): void {
    F::payant($this->org);
    $silver = F::version('silver');
    foreach ([['subscription', ['status' => 'past_due']], ['subscription_cancelling', []], ['subscription_canceled', []]] as [$fixture, $remplacements]) {
        $this->stripe->on('GET', $this->chemin, F::subscription($fixture, $this->org->id, $silver, $remplacements));
        $this->stripe->on('GET', $this->chemin, F::subscription($fixture, $this->org->id, $silver, $remplacements));
    }
    $evenement = fn (): string => F::event('invoice.paid', S::fixture('Billing/event_invoice_paid')['data']['object']);

    F::webhook($this, $evenement())->assertOk();
    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::PastDue);

    F::webhook($this, $evenement())->assertOk();
    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::Cancelling)
        ->and(F::local($this->org)->billing_interval)->toBe(BillingInterval::Year);

    F::webhook($this, F::event('customer.subscription.deleted', F::subscription('subscription_canceled', $this->org->id, $silver)))->assertOk();
    $local = F::local($this->org);
    expect($local->status)->toBe(SubscriptionStatus::Free)
        ->and($local->plan_version_id)->toBe(F::version('free'))
        ->and($local->provider_subscription_id)->toBeNull()
        ->and($local->provider_customer_id)->toBe(F::CUSTOMER)
        ->and($local->billing_interval)->toBeNull()
        ->and($local->current_period_end)->toBeNull();
});

it('applique l’état relu sous verrou, pas un état lu avant une résiliation concurrente', function (): void {
    F::payant($this->org);
    $silver = F::version('silver');
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, $silver));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_canceled', $this->org->id, $silver));

    F::webhook($this, F::event('invoice.paid', S::fixture('Billing/event_invoice_paid')['data']['object']))->assertOk();

    $local = F::local($this->org);
    expect($local->status)->toBe(SubscriptionStatus::Free)
        ->and($local->provider_subscription_id)->toBeNull()
        ->and($this->stripe->calls('GET', $this->chemin))->toHaveCount(2);
});

it('ignore un état relu sous verrou qui désigne une autre organisation', function (): void {
    F::payant($this->org);
    $silver = F::version('silver');
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription', $this->org->id, $silver));
    $this->stripe->on('GET', $this->chemin, F::subscription('subscription_canceled', Q::organisation()->id, $silver));

    F::webhook($this, F::event('invoice.paid', S::fixture('Billing/event_invoice_paid')['data']['object']))->assertOk();

    $local = F::local($this->org);
    expect($local->status)->toBe(SubscriptionStatus::Active)
        ->and($local->provider_subscription_id)->toBe(F::SUBSCRIPTION);
});

it('n’écrase pas une formule payante par un second abonnement Stripe', function (): void {
    F::payant($this->org);
    $second = 'sub_1UleZZP8RUGP7jqXsecond00';
    $this->stripe->on('GET', "/v1/subscriptions/{$second}", F::subscription('subscription', $this->org->id, F::version('gold'), ['id' => $second]));

    F::webhook($this, F::event('customer.subscription.created', F::subscription('subscription', $this->org->id, F::version('gold'), ['id' => $second])))->assertOk();

    $local = F::local($this->org);
    expect($local->provider_subscription_id)->toBe(F::SUBSCRIPTION)
        ->and($local->plan_version_id)->toBe(F::version('silver'))
        ->and(AuditLog::query()->where('action', 'subscriptions.billing.duplicate_subscription')->count())->toBe(1);
});

it('accuse réception sans appel des événements non suivis', function (): void {
    F::webhook($this, F::event('customer.created', S::fixture('Billing/customer')))->assertOk();

    expect($this->stripe->requests)->toBeEmpty()
        ->and(BillingProviderEvent::query()->whereNotNull('processed_at')->count())->toBe(1);
});

it('laisse Stripe rejouer l’événement quand la relecture échoue', function (): void {
    F::client($this->org);
    $this->stripe->on('GET', $this->chemin, ['error' => ['type' => 'api_error', 'message' => 'panne']], 500);
    $corps = F::event('checkout.session.completed', ($this->session)());

    F::webhook($this, $corps)->assertStatus(502);

    expect(BillingProviderEvent::query()->whereNull('processed_at')->count())->toBe(1);

    $this->stripe->only('GET', $this->chemin, F::subscription('subscription', $this->org->id, F::version('silver')));
    F::webhook($this, $corps)->assertOk();
    expect(F::local($this->org)->status)->toBe(SubscriptionStatus::Active);
});
