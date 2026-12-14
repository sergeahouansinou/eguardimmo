<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Payments\Models\OnlinePayment;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Money\Money;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    $this->semer = function (string $statut, int $montant, ?int $frais = null, ?string $echec = null): array {
        ['bail' => $bail, 'locataire' => $locataire] = $jeu = C::bail($this->org);
        L::dans($this->org, function () use ($bail, $locataire, $statut, $montant, $frais, $echec): void {
            $paiement = OnlinePayment::query()->create([
                'lease_id' => $bail->id, 'party_id' => $locataire->id, 'created_by_user_id' => User::factory()->create()->id,
                'installment_ids' => [], 'installments_hash' => hash('sha256', Str::random()), 'amount' => Money::EUR($montant), 'currency' => 'EUR',
                'method' => 'card', 'status' => $statut, 'provider' => 'fake', 'client_id' => (string) Str::uuid7(),
                'confirmed_at' => $statut === 'succeeded' ? now() : null, 'failure_code' => $echec,
            ]);

            if ($frais !== null) {
                $paiement->forceFill(['provider_fee' => Money::EUR($frais), 'application_fee' => Money::EUR(10), 'net_amount' => Money::EUR($montant - $frais - 10), 'fees_recorded_at' => now()])->save();
            }
        });

        return $jeu;
    };
    $this->url = "/api/v1/org/{$this->org->id}/online-payments/overview";
});

it('rend les paiements en ligne avec KPI, onglets, frais relevés et filtres', function (): void {
    ['locataire' => $paye, 'lot' => $lot] = ($this->semer)('succeeded', 70000, 200);
    ($this->semer)('succeeded', 30000);
    ($this->semer)('processing', 40000);
    ($this->semer)('failed', 50000, null, 'card_declined');
    ($this->semer)('expired', 1000);
    $this->actingAs(L::titulaire($this->org));

    $reponse = $this->getJson($this->url)->assertOk();

    expect($reponse->headers->get('Cache-Control'))->toContain('no-store')
        ->and($reponse->json('meta.tabs'))->toBe(['all' => 5, 'paid' => 2, 'processing' => 1, 'failed' => 1])
        ->and($reponse->json('meta.kpis.paid.amount.amount'))->toBe(100000)
        ->and($reponse->json('meta.kpis.processing'))->toBe(['amount' => ['amount' => 40000, 'currency' => 'EUR'], 'count' => 1])
        ->and($reponse->json('meta.kpis.failed.count'))->toBe(1)
        ->and($reponse->json('meta.kpis.failed.latest.failure_code'))->toBe('card_declined')
        ->and($reponse->json('meta.kpis.fees.amount.amount'))->toBe(210)
        ->and($reponse->json('meta.kpis.fees.pending_count'))->toBe(1);

    $this->getJson($this->url.'?tab=paid&q='.urlencode($paye->display_name).'&in=tenant')->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.fees.total.amount', 210)
        ->assertJsonPath('data.0.net.amount', 69790)
        ->assertJsonPath('data.0.unit.id', $lot->id);
    $this->getJson($this->url.'?state=cancelled')->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.status', 'expired');
    $this->getJson($this->url.'?method=direct_debit')->assertOk()->assertJsonCount(0, 'data');
    $this->getJson($this->url.'?property='.$lot->property_id)->assertOk()->assertJsonCount(1, 'data');
});

it('refuse l’anonyme, les paramètres hors liste et une autre organisation', function (): void {
    $this->getJson($this->url)->assertUnauthorized();
    $this->actingAs(L::titulaire($this->org));

    foreach (['tab=cancelled', 'method=cash', 'from=2026', 'property=abc'] as $requete) {
        $this->getJson($this->url.'?'.$requete)->assertUnprocessable();
    }

    T::comme($this, L::titulaire(T::organisation('Immo Loire')))->getJson($this->url)->assertNotFound();
});

it('lit les paiements en un nombre de requêtes indépendant du nombre de lignes', function (): void {
    $compter = function (): int {
        T::comme($this, L::titulaire($this->org));
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson($this->url.'?per_page=100')->assertOk();
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };
    ($this->semer)('succeeded', 1000);
    $peu = $compter();

    foreach (range(1, 6) as $i) {
        ($this->semer)('processing', 1000 * $i);
    }

    expect($compter())->toBe($peu);
});
