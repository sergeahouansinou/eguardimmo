<?php

declare(strict_types=1);

use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    $this->semer = function (int $verse): array {
        $jeu = C::bail($this->org);
        C::emises($this->org, $jeu['bail'], $this);
        C::payer($this, $this->org, $jeu['bail'], $verse)->assertCreated();

        return $jeu;
    };
});

it('rend les loyers du mois avec KPI, onglets, totaux et colonnes', function (): void {
    ['bail' => $solde, 'locataire' => $locataire, 'lot' => $lot] = ($this->semer)(70000);
    ($this->semer)(20000);
    $this->actingAs(L::titulaire($this->org));

    $reponse = $this->getJson(C::url($this->org, '/overview?month=2026-11&sort=outstanding&direction=desc'))->assertOk();

    expect($reponse->headers->get('Cache-Control'))->toContain('no-store')
        ->and($reponse->json('meta.tabs'))->toBe(['all' => 2, 'unpaid' => 1, 'receipts_pending' => 0])
        ->and($reponse->json('meta.kpis.called'))->toBe(['amount' => ['amount' => 140000, 'currency' => 'EUR'], 'count' => 2])
        ->and($reponse->json('meta.kpis.collected'))->toBe(['amount' => ['amount' => 90000, 'currency' => 'EUR'], 'rate_percent' => 64])
        ->and($reponse->json('meta.kpis.outstanding.amount.amount'))->toBe(50000)
        ->and($reponse->json('meta.kpis.receipts'))->toBe(['issued' => 1, 'awaiting_payment' => 1])
        ->and($reponse->json('meta.totals.outstanding.amount'))->toBe(50000)
        ->and($reponse->json('data.0.amounts.outstanding.amount'))->toBe(50000)
        ->and($reponse->json('data.1.lease.id'))->toBe($solde->id)
        ->and($reponse->json('data.1.unit.id'))->toBe($lot->id)
        ->and($reponse->json('data.1.tenant.id'))->toBe($locataire->id)
        ->and($reponse->json('data.1.receipt.number'))->not->toBeNull();

    $this->getJson(C::url($this->org, '/overview?month=2026-11&tab=unpaid'))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.tabs.all', 2);
    $this->getJson(C::url($this->org, '/overview?month=2026-11&status=paid&in=lease&q='.$solde->reference))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.lease.id', $solde->id);
    $this->getJson(C::url($this->org, '/overview?month=2026-11&q=introuvable'))->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.total', 0)->assertJsonPath('meta.kpis.called.count', 2);
    $this->getJson(C::url($this->org, '/overview?month=2025-03'))->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.kpis.collected.rate_percent', null);
});

it('refuse les paramètres hors liste, l’anonyme et une autre organisation', function (): void {
    $this->getJson(C::url($this->org, '/overview'))->assertUnauthorized();
    $autre = C::organisation(nom: 'Agence voisine');
    $this->actingAs(L::titulaire($autre));
    $this->getJson(C::url($this->org, '/overview'))->assertNotFound();
    $this->actingAs(L::titulaire($this->org));

    foreach (['month=2026-13', 'tab=autre', 'status=cancelled', 'sort=id', 'per_page=101', 'mandant=abc'] as $requete) {
        $this->getJson(C::url($this->org, "/overview?{$requete}"))->assertUnprocessable();
    }
});

it('lit les loyers du mois en un nombre de requêtes indépendant du nombre de lignes', function (): void {
    $compter = function (): int {
        $this->actingAs(L::titulaire($this->org));
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(C::url($this->org, '/overview?month=2026-11&per_page=100'))->assertOk();
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };
    ($this->semer)(20000);
    ($this->semer)(20000);
    $peu = $compter();

    foreach (range(1, 6) as $i) {
        ($this->semer)(20000);
    }

    expect($compter())->toBe($peu);
});
