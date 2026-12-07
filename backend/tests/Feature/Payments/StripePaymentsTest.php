<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Payments\Actions\OnboardPaymentAccount;
use App\Modules\Payments\Gateways\PaymentGateway;
use App\Modules\Payments\Models\PaymentAccount;
use App\Modules\Payments\Models\PaymentFeeSchedule;
use App\Modules\Payments\Support\PlatformFees;
use App\Shared\Http\ApiProblem;
use Carbon\CarbonImmutable;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Money\Money;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as LR;
use Tests\Feature\Payments\StripeContext as S;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantRentContext as R;
use Tests\Feature\Tenant\TenantWriteContext;

beforeEach(function (): void {
    C::preparer($this);
    $this->stripe = S::install();
    $this->org = T::organisation();
    $this->moi = R::facture($this, $this->org);
    $this->ouvrir = fn () => L::dans($this->org, fn () => PaymentAccount::query()->create(['provider' => 'stripe', 'provider_account_id' => S::ACCOUNT, 'status' => 'ready', 'onboarded_at' => now()]));
    $this->payer = fn () => T::comme($this, $this->moi['user'])->postJson('/api/v1/tenant/online-payments', [
        'lease' => $this->moi['lease']->id,
        'installments' => [$this->moi['installment']->id],
        'method' => 'card',
        'client_id' => (string) Str::uuid7(),
    ]);
    $this->creer = function (): array {
        ($this->ouvrir)();
        $this->stripe->on('POST', '/v1/payment_intents', S::fixture('payment_intent'));

        return ($this->payer)()->assertCreated()->json('data');
    };
    $this->notifier = function (array $evenement, ?string $signature = null) {
        auth()->forgetGuards();
        $corps = (string) json_encode($evenement);

        return $this->call('POST', '/api/v1/webhooks/payments/stripe', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
            'HTTP_STRIPE_SIGNATURE' => $signature ?? S::signature($corps),
        ], $corps);
    };
    $this->ligne = fn (string $id) => DB::table('online_payments')->where('id', $id)->first();
});

afterEach(function (): void {
    S::uninstall();
});

it('ouvre un seul compte connecté au comportement Standard, rend le lien d\'inscription, puis suit son état par notification', function (): void {
    $titulaire = L::titulaire($this->org);
    $this->stripe->on('POST', '/v1/accounts', S::fixture('account'))
        ->on('POST', '/v1/account_links', S::fixture('account_link'))
        ->on('GET', '/v1/accounts/'.S::ACCOUNT, S::fixture('account', ['details_submitted' => true]));

    $premier = L::dans($this->org, fn () => app(OnboardPaymentAccount::class)->handle($titulaire));
    $creation = $this->stripe->calls('POST', '/v1/accounts')[0];

    expect($premier['onboarding_url'])->toBe('https://connect.stripe.com/setup/c/acct_1Nv0FGQ9RKHgCVdK/TqckGNUHg2mG')
        ->and($premier['account']->status->value)->toBe('pending')
        ->and($creation['params'])->toMatchArray([
            'country' => 'FR',
            'controller' => ['fees' => ['payer' => 'account'], 'losses' => ['payments' => 'stripe'], 'requirement_collection' => 'stripe', 'stripe_dashboard' => ['type' => 'full']],
            'metadata' => ['organization_id' => $this->org->id],
        ])
        ->and($creation['headers']['Idempotency-Key'])->toBe('eguardimmo-account-'.$this->org->id)
        ->and($this->stripe->calls('POST', '/v1/account_links')[0]['params'])->toMatchArray(['account' => S::ACCOUNT, 'type' => 'account_onboarding']);

    L::dans($this->org, fn () => app(OnboardPaymentAccount::class)->handle($titulaire));
    expect($this->stripe->calls('POST', '/v1/accounts'))->toHaveCount(1)
        ->and($this->stripe->calls('GET', '/v1/accounts/'.S::ACCOUNT))->toHaveCount(1);

    $pret = S::fixture('account', ['charges_enabled' => true, 'payouts_enabled' => true, 'details_submitted' => true]);
    $restreint = S::fixture('account', ['charges_enabled' => true, 'payouts_enabled' => false, 'details_submitted' => true]);
    $statut = fn () => DB::table('payment_accounts')->where('provider_account_id', S::ACCOUNT)->value('status');

    $this->stripe->only('GET', '/v1/accounts/'.S::ACCOUNT, $pret);
    ($this->notifier)(S::event('account.updated', $pret))->assertOk();
    expect($statut())->toBe('ready')->and(TenantWriteContext::actions())->toContain('payments.account.onboarded');

    $this->stripe->only('GET', '/v1/accounts/'.S::ACCOUNT, $restreint);
    ($this->notifier)(S::event('account.updated', $restreint))->assertOk();
    expect($statut())->toBe('restricted')->and(TenantWriteContext::actions())->toContain('payments.account.restricted');

    $this->stripe->only('GET', '/v1/accounts/'.S::ACCOUNT, $pret);
    ($this->notifier)(S::event('account.updated', S::fixture('account')))->assertOk();
    expect($statut())->toBe('ready')
        ->and($this->stripe->calls('GET', '/v1/accounts/'.S::ACCOUNT))->toHaveCount(4);
});

it('relit le compte chez Stripe à chaque notification : une notification ancienne arrivée en retard ne referme pas le paiement en ligne', function (): void {
    ($this->ouvrir)();
    $this->stripe->only('GET', '/v1/accounts/'.S::ACCOUNT, S::fixture('account', ['charges_enabled' => true, 'payouts_enabled' => true, 'details_submitted' => true]));

    ($this->notifier)(S::event('account.updated', S::fixture('account')))->assertOk();
    expect(DB::table('payment_accounts')->where('provider_account_id', S::ACCOUNT)->value('status'))->toBe('ready');

    $this->stripe->only('GET', '/v1/accounts/'.S::ACCOUNT, ['error' => ['type' => 'api_error', 'message' => 'An unknown error occurred']], 500);
    ($this->notifier)(S::event('account.updated', S::fixture('account')))->assertStatus(503);
    expect(DB::table('payment_accounts')->where('provider_account_id', S::ACCOUNT)->value('status'))->toBe('ready');
});

it('refuse qu\'un même compte connecté appartienne à deux organisations', function (): void {
    ($this->ouvrir)();
    $autre = T::organisation();

    expect(fn () => L::dans($autre, fn () => PaymentAccount::query()->create(['provider' => 'stripe', 'provider_account_id' => S::ACCOUNT, 'status' => 'ready', 'onboarded_at' => now()])))
        ->toThrow(UniqueConstraintViolationException::class);
});

it('refuse d\'ouvrir un compte pour un siège hors des pays où Stripe accepte des commerçants, sans appel', function (): void {
    expect(fn () => app(PaymentGateway::class)->onboard((string) Str::uuid7(), null, 'BJ'))
        ->toThrow(fn (ApiProblem $p) => expect($p->problemCode)->toBe('payment_country_unsupported'))
        ->and($this->stripe->requests)->toBe([]);
});

it('crée l\'intention sur le compte connecté avec la commission TTC et rend de quoi ouvrir la fenêtre de paiement', function (): void {
    $vue = ($this->creer)();
    $appel = $this->stripe->calls('POST', '/v1/payment_intents')[0];
    $ligne = ($this->ligne)($vue['id']);

    expect($vue)->toMatchArray([
        'status' => 'pending',
        'presentation' => 'sheet',
        'redirect_url' => null,
        'client_secret' => 'pi_fixture_secret_fixture',
        'publishable_key' => 'pk_test_eguardimmo',
        'account' => S::ACCOUNT,
    ])
        ->and($appel['headers'])->toMatchArray(['Stripe-Account' => S::ACCOUNT, 'Idempotency-Key' => 'eguardimmo-payment-'.$vue['id']])
        ->and($appel['params'])->toMatchArray(['amount' => 65000, 'currency' => 'eur', 'allowed_payment_method_types' => ['card'], 'application_fee_amount' => 108, 'metadata' => ['online_payment_id' => $vue['id']]])
        ->and($ligne->provider_reference)->toBe(S::INTENT)
        ->and($ligne->provider_account_id)->toBe(S::ACCOUNT)
        ->and($ligne->application_fee)->toBe(108)
        ->and($ligne->fee_schedule_id)->toBe(PaymentFeeSchedule::query()->where('country', 'FR')->value('id'))
        ->and($ligne->client_secret)->not->toContain('secret_fixture');

    expect(T::comme($this, $this->moi['user'])->getJson("/api/v1/tenant/online-payments/{$vue['id']}")->json('data.client_secret'))->toBe($vue['client_secret']);
});

it('ne donne la clé de la fenêtre qu\'au payeur, et seulement tant que le paiement attend sa saisie', function (): void {
    $vue = ($this->creer)();
    $coloc = T::colocataire($this->org, $this->moi['lease']);
    $compteColoc = User::factory()->create();
    R::rattacher($this->org, $coloc, $compteColoc);
    $autre = T::locataire(T::organisation('Immo Loire'));

    foreach ([$compteColoc, $autre['user']] as $intrus) {
        $lecture = T::comme($this, $intrus)->getJson("/api/v1/tenant/online-payments/{$vue['id']}")->assertNotFound();
        expect($lecture->getContent())->not->toContain('_secret_');
    }

    $reprise = T::comme($this, $compteColoc)->postJson('/api/v1/tenant/online-payments', [
        'lease' => $this->moi['lease']->id,
        'installments' => [$this->moi['installment']->id],
        'method' => 'card',
        'client_id' => DB::table('online_payments')->where('id', $vue['id'])->value('client_id'),
    ])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    expect($reprise->getContent())->not->toContain('_secret_');

    DB::table('online_payments')->where('id', $vue['id'])->update(['status' => 'processing']);
    expect(T::comme($this, $this->moi['user'])->getJson("/api/v1/tenant/online-payments/{$vue['id']}")->assertOk()->json('data'))->toMatchArray([
        'status' => 'processing',
        'presentation' => 'sheet',
        'client_secret' => null,
        'publishable_key' => null,
        'account' => null,
    ]);
});

it('confirme par notification signée du compte connecté, enregistre les frais réels et retire la clé du client', function (): void {
    $vue = ($this->creer)();
    $this->stripe->on('GET', '/v1/payment_intents/'.S::INTENT, S::succeededIntent());

    ($this->notifier)(S::event('payment_intent.succeeded', S::fixture('payment_intent', ['status' => 'succeeded', 'amount_received' => 65000])))->assertOk();
    $ligne = ($this->ligne)($vue['id']);

    expect($ligne->status)->toBe('succeeded')
        ->and([$ligne->provider_fee, $ligne->application_fee, $ligne->net_amount])->toBe([1000, 108, 63892])
        ->and($ligne->fees_recorded_at)->not->toBeNull()
        ->and($ligne->client_secret)->toBeNull()
        ->and($this->stripe->calls('GET', '/v1/payment_intents/'.S::INTENT)[0]['params'])->toBe(['expand' => ['latest_charge.balance_transaction']])
        ->and($this->stripe->calls('GET', '/v1/payment_intents/'.S::INTENT)[0]['headers']['Stripe-Account'])->toBe(S::ACCOUNT)
        ->and(DB::table('rent_payments')->count())->toBe(1);

    expect(T::comme($this, $this->moi['user'])->getJson("/api/v1/tenant/online-payments/{$vue['id']}")->json('data'))->toMatchArray([
        'status' => 'succeeded',
        'presentation' => 'sheet',
        'redirect_url' => null,
        'client_secret' => null,
        'publishable_key' => null,
        'account' => null,
    ]);

    $titulaire = L::titulaire($this->org);
    $equipe = LR::changerDeCompte($this, $titulaire)->getJson("/api/v1/org/{$this->org->id}/online-payments")->assertOk()->json('data.0');
    expect($equipe)->toMatchArray([
        'provider_fee' => ['amount' => 1000, 'currency' => 'EUR'],
        'application_fee' => ['amount' => 108, 'currency' => 'EUR'],
        'net_amount' => ['amount' => 63892, 'currency' => 'EUR'],
    ])->and($equipe)->not->toHaveKey('client_secret');
});

it('ignore la notification d\'un autre compte connecté, une signature fausse ou périmée, et un refus de carte qui laisse réessayer', function (): void {
    Log::spy();
    $vue = ($this->creer)();
    $succes = S::fixture('payment_intent', ['status' => 'succeeded', 'amount_received' => 65000]);

    ($this->notifier)(S::event('payment_intent.succeeded', $succes, 'acct_1AutreCompteConnecte'))->assertOk();
    Log::shouldHaveReceived('critical')->withArgs(fn (string $message): bool => str_contains($message, 'autre compte connecté'))->once();

    $evenement = S::event('payment_intent.succeeded', $succes);
    $corps = (string) json_encode($evenement);
    ($this->notifier)($evenement, S::signature($corps, 'whsec_faux'))->assertUnauthorized()->assertJsonPath('code', 'webhook_signature_invalid');
    ($this->notifier)($evenement, S::signature($corps, S::SECRET, time() - 3600))->assertUnauthorized();
    ($this->notifier)(S::event('payment_intent.succeeded', $succes, null))->assertOk();

    $refus = S::fixture('payment_intent', ['last_payment_error' => ['code' => 'card_declined', 'decline_code' => 'insufficient_funds', 'type' => 'card_error', 'payment_method_type' => 'card']]);
    ($this->notifier)(S::event('payment_intent.payment_failed', $refus))->assertOk();

    expect(($this->ligne)($vue['id'])->status)->toBe('pending')
        ->and(DB::table('rent_payments')->count())->toBe(0);
});

it('rend définitif l\'échec d\'un prélèvement SEPA, avec son code', function (): void {
    $sepa = S::fixture('payment_intent', ['payment_method_types' => ['sepa_debit'], 'last_payment_error' => ['code' => 'insufficient_funds', 'type' => 'invalid_request_error', 'payment_method_type' => 'sepa_debit']]);
    $corps = (string) json_encode(S::event('payment_intent.payment_failed', $sepa));
    $lu = app(PaymentGateway::class)->readWebhook($corps, S::signature($corps));

    expect($lu->status?->value)->toBe('failed')->and($lu->failureCode)->toBe('insufficient_funds')->and($lu->connectedAccountId)->toBe(S::ACCOUNT);
});

it('laisse les frais en attente si Stripe ne répond pas, puis les relit au rapprochement', function (): void {
    $vue = ($this->creer)();
    $this->stripe->on('GET', '/v1/payment_intents/'.S::INTENT, ['error' => ['type' => 'api_error', 'message' => 'An unknown error occurred']], 500)
        ->on('GET', '/v1/payment_intents/'.S::INTENT, S::succeededIntent());

    ($this->notifier)(S::event('payment_intent.succeeded', S::fixture('payment_intent', ['status' => 'succeeded', 'amount_received' => 65000])))->assertOk();
    expect(($this->ligne)($vue['id']))->status->toBe('succeeded')->fees_recorded_at->toBeNull()->provider_fee->toBeNull();

    $this->artisan('payments:reconcile')->assertSuccessful();
    expect(($this->ligne)($vue['id']))->provider_fee->toBe(1000)->net_amount->toBe(63892);
});

it('compte en échec un paiement que Stripe refuse de relire sans arrêter le rapprochement, et le signale à la commande', function (): void {
    $vue = ($this->creer)();
    $this->stripe->on('GET', '/v1/payment_intents/'.S::INTENT, ['error' => ['type' => 'invalid_request_error', 'code' => 'account_invalid', 'message' => 'The provided key does not have access to account']], 403);
    Log::spy();

    $this->travel(2)->days();
    $this->artisan('payments:reconcile')
        ->expectsOutputToContain('en échec : 1')
        ->assertFailed();

    expect(($this->ligne)($vue['id']))->status->toBe('pending');
    Log::shouldHaveReceived('error')->withArgs(fn (string $message, array $contexte): bool => str_starts_with($message, 'Rapprochement') && $contexte === ['online_payment_id' => $vue['id']])->once();
});

it('annule chez Stripe une intention jamais payée au-delà du délai d\'abandon, puis l\'expire', function (): void {
    $vue = ($this->creer)();
    $this->stripe->on('GET', '/v1/payment_intents/'.S::INTENT, S::fixture('payment_intent'))
        ->on('GET', '/v1/payment_intents/'.S::INTENT, S::fixture('payment_intent', ['status' => 'canceled', 'cancellation_reason' => 'abandoned']))
        ->on('POST', '/v1/payment_intents/'.S::INTENT.'/cancel', S::fixture('payment_intent', ['status' => 'canceled', 'cancellation_reason' => 'abandoned']));

    $this->travel(8)->days();
    $this->artisan('payments:reconcile')->assertSuccessful();

    expect(($this->ligne)($vue['id']))->status->toBe('expired')->client_secret->toBeNull()
        ->and($this->stripe->calls('POST', '/v1/payment_intents/'.S::INTENT.'/cancel')[0]['headers']['Stripe-Account'])->toBe(S::ACCOUNT);
});

it('ne prélève aucune commission sans barème pour le pays, ni une commission qui atteindrait le montant payé', function (): void {
    expect(app(PlatformFees::class)->for('FR', Money::EUR(108), CarbonImmutable::now())['amount'] ?? null)->toBe(0)
        ->and(app(PlatformFees::class)->for('FR', Money::EUR(109), CarbonImmutable::now())['amount'] ?? null)->toBe(108)
        ->and(app(PlatformFees::class)->for('CA', Money::CAD(65000), CarbonImmutable::now()))->toBeNull()
        ->and(app(PlatformFees::class)->for('FR', Money::EUR(65000), CarbonImmutable::parse('2025-12-31')))->toBeNull();

    DB::table('payment_fee_schedules')->update(['effective_from' => now()->addDay()]);
    $vue = ($this->creer)();

    expect($this->stripe->calls('POST', '/v1/payment_intents')[0]['params'])->not->toHaveKey('application_fee_amount')
        ->and(($this->ligne)($vue['id']))->application_fee->toBeNull()->fee_schedule_id->toBeNull();
});
