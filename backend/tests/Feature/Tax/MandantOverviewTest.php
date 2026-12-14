<?php

declare(strict_types=1);

use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;
use Tests\Feature\Tax\RulesAnnee2026;
use Tests\Feature\Tax\TaxContext as T;

beforeEach(function (): void {
    ['org' => $this->org, 'bail' => $this->bail, 'mandant' => $this->mandant] = R::agence($this);
    config(['tax.gotenberg.url' => 'http://gotenberg.test', 'tax.gotenberg.timeout' => 10]);
    RulesAnnee2026::installer();
});

it('liste les mandants de l’année avec leur état, puis les montants du relevé figé', function (): void {
    R::parcours($this);
    $url = T::url($this->org, '/mandant-statements/overview?year=2026');

    $this->getJson($url)->assertOk()
        ->assertJsonPath('meta.tabs', ['all' => 1, 'to_check' => 0, 'sent' => 0])
        ->assertJsonPath('data.0.mandant.id', $this->mandant->id)
        ->assertJsonPath('data.0.state', 'to_generate')
        ->assertJsonPath('data.0.gross', null)
        ->assertJsonPath('meta.kpis.to_generate.count', 1);

    $this->postJson(T::url($this->org, '/mandant-statements'), ['income_year' => 2026, 'mandant_ids' => [$this->mandant->id]], ['Idempotency-Key' => 'cle-releves-001'])->assertCreated();
    $reponse = $this->getJson($url)->assertOk();

    expect($reponse->json('data.0.gross.amount'))->toBe(65000)
        ->and($reponse->json('data.0.deductible.amount'))->toBe(7900)
        ->and($reponse->json('data.0.net.amount'))->toBe(57100)
        ->and($reponse->json('data.0.regime'))->toBe('real_2044')
        ->and($reponse->json('data.0.state'))->toBeIn(['ready', 'to_check'])
        ->and($reponse->json('meta.kpis.gross'))->toBe(['amount' => ['amount' => 65000, 'currency' => 'EUR'], 'mandants' => 1])
        ->and($reponse->json('meta.years'))->toContain(2026);

    $this->getJson($url.'&sort=deductible&direction=desc')->assertOk()->assertJsonPath('data.0.deductible.amount', 7900);
    $this->getJson($url.'&sort=autre')->assertUnprocessable();
    $this->getJson($url.'&q=introuvable')->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.tabs.all', 1);
});

it('refuse l’anonyme et les paramètres hors liste', function (): void {
    $url = T::url($this->org, '/mandant-statements/overview');
    auth()->forgetGuards();
    $this->getJson($url)->assertUnauthorized();
    $this->actingAs(L::titulaire($this->org));
    $this->getJson($url.'?tab=autre')->assertUnprocessable();
    $this->getJson($url.'?year=26')->assertUnprocessable();
});

it('refuse une autre organisation', function (): void {
    $autre = C::organisation(nom: 'Agence voisine');
    T::comme($this, L::titulaire($autre));
    $this->getJson(T::url($this->org, '/mandant-statements/overview'))->assertNotFound();
});

it('lit les relevés en un nombre de requêtes indépendant du nombre de mandants', function (): void {
    $compter = function (): int {
        T::comme($this, L::titulaire($this->org));
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(T::url($this->org, '/mandant-statements/overview?year=2026'))->assertOk();
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };
    $peu = $compter();

    foreach (range(1, 4) as $i) {
        M::actif($this->org, L::lot($this->org), L::partie($this->org));
    }

    expect($compter())->toBe($peu);
});
