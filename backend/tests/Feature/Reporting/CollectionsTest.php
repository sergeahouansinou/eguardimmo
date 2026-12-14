<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\OrganizationKind;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;
use Tests\Feature\Tenant\TenantContext as T;

beforeEach(function (): void {
    ['org' => $this->org, 'bail' => $this->bail, 'mandant' => $this->mandant] = R::agence($this);
    C::emises($this->org, $this->bail, $this, '2026-12-14 10:00:00');
    T::comme($this, L::titulaire($this->org));
    $this->url = R::url($this->org, '/collections');
});

it('liste les encaissements de la période avec KPI, honoraires estimés et rapprochement', function (): void {
    C::payer($this, $this->org, $this->bail, 30000, ['received_on' => '2026-12-10', 'reference' => 'VIR DECEMBRE'])->assertCreated();
    T::comme($this, L::titulaire($this->org));

    $reponse = $this->getJson($this->url)->assertOk()
        ->assertJsonPath('meta.period', ['from' => '2026-12-01', 'to' => '2026-12-31'])
        ->assertJsonPath('meta.tabs.received', 1)
        ->assertJsonPath('meta.tabs.rejected', 0)
        ->assertJsonPath('meta.kpis.collected.amount.amount', 30000)
        ->assertJsonPath('meta.kpis.collected.count', 1)
        ->assertJsonPath('data.0.amount.amount', 30000)
        ->assertJsonPath('data.0.reference', 'VIR DECEMBRE')
        ->assertJsonPath('data.0.lease.id', $this->bail->id)
        ->assertJsonPath('data.0.mandant.id', $this->mandant->id)
        ->assertJsonPath('data.0.fees.estimated', true)
        ->assertJsonPath('data.0.advance.amount', 0);

    expect($reponse->json('data.0.fees.amount.amount'))->toBeGreaterThan(0)
        ->and($reponse->json('data.0.state'))->toBeIn(['not_applicable', 'unmatched'])
        ->and($reponse->json('data.0.allocations'))->not->toBeEmpty()
        ->and($reponse->json('meta.kpis.remaining.amount.amount'))->toBe($reponse->json('meta.kpis.called.amount.amount') - $reponse->json('meta.kpis.called.collected.amount'));

    $this->getJson($this->url.'?q=decembre&in=reference&method[]=transfer')->assertOk()->assertJsonCount(1, 'data');
    $this->getJson($this->url.'?method[]=cash')->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.tabs.received', 1);
    $this->getJson($this->url.'?from=2026-11-01&to=2026-11-30&compare_from=2026-12-01&compare_to=2026-12-31')->assertOk()
        ->assertJsonCount(0, 'data')
        ->assertJsonPath('meta.comparison.amount.amount', 30000)
        ->assertJsonPath('meta.comparison.count', 1);
});

it('simule l’imputation d’un paiement sans rien enregistrer', function (): void {
    $avant = DB::table('rent_payments')->count();
    $reponse = $this->getJson($this->url.'/preview?lease='.$this->bail->id)->assertOk();
    $du = $reponse->json('data.due_total.amount');

    expect($du)->toBeGreaterThan(0)
        ->and($reponse->json('data.default_amount.amount'))->toBe($reponse->json('data.open_installments.0.outstanding.amount'))
        ->and($reponse->json('data.mandant.id'))->toBe($this->mandant->id)
        ->and($reponse->json('data.owner_share.amount'))->toBe($reponse->json('data.amount.amount') - $reponse->json('data.fees.amount.amount'));

    $this->getJson($this->url.'/preview?lease='.$this->bail->id.'&amount='.($du + 500))->assertOk()
        ->assertJsonPath('data.advance.amount', 500)
        ->assertJsonPath('data.remaining_due.amount', 0);
    expect(DB::table('rent_payments')->count())->toBe($avant);
});

it('refuse l’anonyme et les paramètres hors liste', function (): void {
    foreach (['?tab=autre', '?from=2026-12-01', '?from=2024-01-01&to=2026-12-01', '?method[]=charge_credit', '?mandant=1', '/preview', '/preview?lease=abc'] as $requete) {
        $this->getJson($this->url.$requete)->assertUnprocessable();
    }

    auth()->forgetGuards();
    $this->getJson($this->url)->assertUnauthorized();
    $this->getJson($this->url.'/preview?lease='.$this->bail->id)->assertUnauthorized();
});

it('refuse une autre organisation et le bail d’un autre', function (): void {
    $autre = C::organisation(nom: 'Agence voisine');
    T::comme($this, L::titulaire($autre));

    $this->getJson($this->url)->assertNotFound();
    $this->getJson(R::url($autre, '/collections/preview?lease='.$this->bail->id))->assertNotFound();
});

it('est réservé aux agences', function (): void {
    $bailleur = C::organisation(OrganizationKind::Individual, 'M. Seul');
    T::comme($this, L::titulaire($bailleur));

    $this->getJson(R::url($bailleur, '/collections'))->assertForbidden();
});

it('lit les encaissements en un nombre de requêtes indépendant du nombre de lignes', function (): void {
    $compter = function (): int {
        T::comme($this, L::titulaire($this->org));
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson($this->url.'?per_page=100')->assertOk();
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };
    C::payer($this, $this->org, $this->bail, 1000, ['received_on' => '2026-12-02'])->assertCreated();
    $peu = $compter();

    foreach (range(1, 5) as $i) {
        T::comme($this, L::titulaire($this->org));
        C::payer($this, $this->org, $this->bail, 1000 + $i, ['received_on' => '2026-12-0'.$i])->assertCreated();
    }

    expect($compter())->toBe($peu);
});
