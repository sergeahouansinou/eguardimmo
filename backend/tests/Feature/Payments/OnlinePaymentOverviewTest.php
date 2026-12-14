<?php

declare(strict_types=1);

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Models\Organization;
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

it('fige compteurs, totaux, lignes et ordre avec et sans dates', function (): void {
    $semer = function (string $instant, string $statut, int $montant, ?int $frais = null, ?string $echec = null): array {
        $this->travelTo($instant);
        $jeu = ($this->semer)($statut, $montant, $frais, $echec);
        $id = L::dans($this->org, fn (): string => OnlinePayment::query()->where('lease_id', $jeu['bail']->id)->value('id'));

        return [...$jeu, 'id' => $id];
    };
    $ancien = $semer('2026-09-10 09:00:00', 'succeeded', 70000, 200);
    $echecAncien = $semer('2026-10-02 09:00:00', 'failed', 20000, null, 'expired_card');
    $annule = $semer('2026-10-20 09:00:00', 'cancelled', 1000);
    $paye = $semer('2026-11-03 09:00:00', 'succeeded', 30000, 100);
    $echec = $semer('2026-11-05 09:00:00', 'failed', 50000, null, 'card_declined');
    $sansFrais = $semer('2026-11-10 09:00:00', 'succeeded', 45000);
    $attente = $semer('2026-11-16 09:00:00', 'pending', 40000);
    $this->travelTo(C::AUJOURDHUI);
    $this->actingAs(L::titulaire($this->org));

    $lire = fn (string $requete = '') => $this->getJson($this->url.$requete)->assertOk();
    $ids = fn (string $requete) => array_column($lire($requete)->json('data'), 'id');
    $eur = fn (int $montant): array => ['amount' => $montant, 'currency' => 'EUR'];
    $onglets = ['all' => 7, 'paid' => 3, 'processing' => 1, 'failed' => 2];
    $kpis = [
        'paid' => ['month' => '2026-11', 'amount' => $eur(75000), 'count' => 2],
        'processing' => ['amount' => $eur(40000), 'count' => 1],
        'failed' => ['month' => '2026-11', 'count' => 1, 'latest' => ['id' => $echec['id'], 'tenant' => $echec['locataire']->display_name, 'method' => 'card', 'failure_code' => 'card_declined']],
        'fees' => ['month' => '2026-11', 'amount' => $eur(110), 'pending_count' => 1],
    ];
    $tout = $lire();

    expect($tout->json('meta.tabs'))->toBe($onglets)
        ->and($tout->json('meta.kpis'))->toBe($kpis)
        ->and($tout->json('meta.total'))->toBe(7)
        ->and($tout->json('meta.choices.properties'))->toHaveCount(7)
        ->and(array_column($tout->json('data'), 'id'))->toBe([$attente['id'], $sansFrais['id'], $echec['id'], $paye['id'], $annule['id'], $echecAncien['id'], $ancien['id']])
        ->and($tout->json('data.6.fees'))->toBe(['total' => $eur(210), 'provider' => $eur(200), 'application' => $eur(10)])
        ->and($tout->json('data.6.net'))->toBe($eur(69790))
        ->and($tout->json('data.1.fees'))->toBeNull()
        ->and($tout->json('data.6.unit.id'))->toBe($ancien['lot']->id)
        ->and($tout->json('data.6.lease.id'))->toBe($ancien['bail']->id);

    $periode = $lire('?from=2026-10-02&to=2026-11-05');

    expect($periode->json('meta.tabs'))->toBe($onglets)
        ->and($periode->json('meta.kpis'))->toBe($kpis)
        ->and($periode->json('meta.choices'))->toBe($tout->json('meta.choices'))
        ->and($periode->json('meta.total'))->toBe(4)
        ->and(array_column($periode->json('data'), 'id'))->toBe([$echec['id'], $paye['id'], $annule['id'], $echecAncien['id']])
        ->and($ids('?tab=paid&to=2026-09-10'))->toBe([$ancien['id']])
        ->and($ids('?tab=failed&from=2026-11-01'))->toBe([$echec['id']])
        ->and($ids('?tab=processing'))->toBe([$attente['id']])
        ->and($ids('?tab=paid&state=failed'))->toBe([])
        ->and($ids('?state=cancelled'))->toBe([$annule['id']])
        ->and($ids('?method=card&from=2026-11-16'))->toBe([$attente['id']])
        ->and($ids('?property='.$paye['lot']->property_id))->toBe([$paye['id']])
        ->and($ids('?q='.urlencode($paye['locataire']->display_name).'&in=tenant'))->toBe([$paye['id']])
        ->and($ids('?q='.urlencode($paye['bail']->reference).'&in=reference'))->toBe([$paye['id']])
        ->and($ids('?q='.urlencode($paye['lot']->reference).'&in=property&from=2026-11-04'))->toBe([])
        ->and($ids('?q=introuvable-xyz'))->toBe([])
        ->and($ids('?sort=amount'))->toBe([$ancien['id'], $echec['id'], $sansFrais['id'], $attente['id'], $paye['id'], $echecAncien['id'], $annule['id']])
        ->and($ids('?sort=date&direction=asc&per_page=3&page=2'))->toBe([$paye['id'], $echec['id'], $sansFrais['id']])
        ->and($ids('?sort=tenant'))->toHaveCount(7)
        ->and($lire('?per_page=3&page=3')->json('meta.last_page'))->toBe(3);
});

it('ne laisse rien d’une autre organisation entrer dans les chiffres, les lignes et les choix', function (): void {
    $remplir = function (Organization $org, int $base): void {
        $courante = $this->org;
        $this->org = $org;

        foreach ([
            ['2026-09-10', 'succeeded', 1, 200, null],
            ['2026-11-03', 'succeeded', 2, 100, null],
            ['2026-11-04', 'succeeded', 3, null, null],
            ['2026-11-05', 'processing', 4, null, null],
            ['2026-11-06', 'failed', 5, null, 'card_declined'],
            ['2026-11-07', 'cancelled', 6, null, null],
        ] as [$jour, $statut, $rang, $frais, $echec]) {
            $this->travelTo("{$jour} 09:00:00");
            ($this->semer)($statut, $base * $rang, $frais, $echec);
        }

        $this->org = $courante;
    };
    $lire = function (): array {
        T::comme($this, L::titulaire($this->org));
        $this->travelTo(C::AUJOURDHUI);

        return array_map(fn (string $requete): array => $this->getJson($this->url.$requete)->assertOk()->json(), [
            '', '?tab=paid', '?tab=processing', '?tab=failed', '?from=2026-11-01&to=2026-11-30',
            '?sort=amount', '?sort=tenant', '?q=a&per_page=2&page=2',
        ]);
    };
    $remplir($this->org, 1000);
    $avant = $lire();

    $voisine = C::organisation(nom: 'Agence voisine');
    $this->travelTo('2026-11-12 09:00:00');
    $remplir($voisine, 70000);
    $this->travelTo('2026-11-14 09:00:00');
    $courante = $this->org;
    $this->org = $voisine;
    ($this->semer)('failed', 990000, null, 'expired_card');
    $this->org = $courante;

    expect($lire())->toBe($avant)
        ->and($avant[0]['meta']['tabs'])->toBe(['all' => 6, 'paid' => 3, 'processing' => 1, 'failed' => 1])
        ->and($avant[0]['meta']['kpis']['failed']['latest']['failure_code'])->toBe('card_declined')
        ->and($avant[0]['meta']['choices']['properties'])->toHaveCount(6);

    T::comme($this, L::titulaire($voisine));
    $chez = $this->getJson("/api/v1/org/{$voisine->id}/online-payments/overview")->assertOk();

    expect($chez->json('meta.tabs.all'))->toBe(7)
        ->and($chez->json('meta.kpis.paid.amount'))->not->toBe($avant[0]['meta']['kpis']['paid']['amount']);
});
