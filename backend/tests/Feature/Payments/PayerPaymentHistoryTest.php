<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Payments\Models\PaymentAccount;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Payments\StripeContext as S;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Tenant\TenantContext as T;
use Tests\Feature\Tenant\TenantRentContext as R;

beforeEach(function (): void {
    C::preparer($this);
    $this->stripe = S::install();
    $this->org = T::organisation();
    $this->moi = R::facture($this, $this->org);
    L::dans($this->org, fn () => PaymentAccount::query()->create(['provider' => 'stripe', 'provider_account_id' => S::ACCOUNT, 'status' => 'ready', 'onboarded_at' => now()]));
    $this->creer = function (array $moi): array {
        $this->stripe->only('POST', '/v1/payment_intents', S::fixture('payment_intent', ['id' => 'pi_'.Str::random(24)]));

        return T::comme($this, $moi['user'])->postJson('/api/v1/tenant/online-payments', [
            'lease' => $moi['lease']->id,
            'installments' => [$moi['installment']->id],
            'method' => 'card',
            'client_id' => (string) Str::uuid7(),
        ])->assertCreated()->json('data');
    };
});

afterEach(function (): void {
    S::uninstall();
});

it('exige un compte connecté et un e-mail vérifié', function (): void {
    T::comme($this, null)->getJson('/api/v1/tenant/online-payments')->assertUnauthorized();

    T::comme($this, User::factory()->unverified()->create())->getJson('/api/v1/tenant/online-payments')->assertForbidden();
});

it('rend l\'historique du payeur sans la clé de la fenêtre de paiement ni l\'adresse hébergée', function (): void {
    $cree = ($this->creer)($this->moi);
    DB::table('online_payments')->where('id', $cree['id'])->update(['status' => 'failed', 'failure_code' => 'insufficient_funds']);

    $reponse = T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments')->assertOk();

    expect($reponse->json('data.0'))->toMatchArray([
        'id' => $cree['id'],
        'lease_id' => $this->moi['lease']->id,
        'status' => 'failed',
        'method' => 'card',
        'failure_code' => 'insufficient_funds',
        'cancellable' => false,
        'confirmed_at' => null,
    ])
        ->and($reponse->json('data.0.installment_ids'))->toBe([$this->moi['installment']->id])
        ->and($reponse->json('data.0.amount.currency'))->toBe('EUR')
        ->and($reponse->json('meta'))->toBe(['has_more' => false, 'next_cursor' => null])
        ->and(array_keys($reponse->json('data.0')))->not->toContain('client_secret', 'publishable_key', 'redirect_url', 'account');
    expect($reponse->getContent())->not->toContain('_secret_');
    expect($reponse->headers->get('Cache-Control'))->toContain('no-store');
});

it('marque annulable seulement un paiement encore en attente', function (): void {
    $cree = ($this->creer)($this->moi);

    T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments')->assertOk()->assertJsonPath('data.0.cancellable', true);

    DB::table('online_payments')->where('id', $cree['id'])->update(['status' => 'processing']);
    T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments')->assertOk()->assertJsonPath('data.0.cancellable', false);
});

it('ne rend jamais le paiement d\'un autre compte, même du même bail ou de la même organisation', function (): void {
    $cree = ($this->creer)($this->moi);
    $autre = T::locataire(T::organisation('Immo Loire'));

    $vide = T::comme($this, $autre['user'])->getJson('/api/v1/tenant/online-payments')->assertOk();
    $coloc = User::factory()->create();

    expect($vide->json('data'))->toBe([])->and($vide->getContent())->not->toContain($cree['id']);
    expect(T::comme($this, $coloc)->getJson('/api/v1/tenant/online-payments')->assertOk()->json('data'))->toBe([]);
});

it('rend une liste vide à un compte sans paiement et pagine par curseur, le plus récent d\'abord', function (): void {
    $this->actingAs(User::factory()->create())->getJson('/api/v1/tenant/online-payments')->assertOk()->assertJsonPath('data', []);

    $premier = ($this->creer)($this->moi);
    DB::table('online_payments')->where('id', $premier['id'])->update(['status' => 'cancelled']);
    $second = ($this->creer)($this->moi);

    $p1 = T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments?per_page=1')->assertOk();
    $p2 = T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments?per_page=1&cursor='.$p1->json('meta.next_cursor'))->assertOk();

    expect($p1->json('data.0.id'))->toBe($second['id'])->and($p1->json('meta.has_more'))->toBeTrue()
        ->and($p2->json('data.0.id'))->toBe($premier['id'])->and($p2->json('meta.has_more'))->toBeFalse();
    T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments?cursor=zzz')->assertUnprocessable();
});

it('limite les lectures à 60 par minute', function (): void {
    foreach (range(1, 60) as $_) {
        T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments')->assertOk();
    }

    T::comme($this, $this->moi['user'])->getJson('/api/v1/tenant/online-payments')->assertTooManyRequests();
});
