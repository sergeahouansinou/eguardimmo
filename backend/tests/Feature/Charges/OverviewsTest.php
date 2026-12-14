<?php

declare(strict_types=1);

use App\Modules\Maintenance\Models\Intervention;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Charges\ChargesContext as H;
use Tests\Feature\Charges\ExercisesContext as E;
use Tests\Feature\Maintenance\MaintenanceContext as M;

beforeEach(fn () => H::preparer($this));

it('rassemble dépenses et factures fournisseurs avec KPI, onglets et filtres', function (): void {
    M::preparer($this);
    $scene = M::agence();
    $scene['property'] = $scene['unit']->property_id;
    $intervention = M::travauxTermines($this, $scene);
    M::facture($this, $scene, $intervention)->assertCreated();
    H::comme($this, $scene['owner']);
    H::depense($this, $scene, ['settlement' => 'paid_by_owner', 'document_on' => now()->toDateString(), 'paid_on' => now()->toDateString()])->assertCreated();

    $reponse = $this->getJson(H::url($scene['org'], '/expenses/overview'))->assertOk();

    expect($reponse->json('meta.tabs'))->toBe(['all' => 2, 'to_approve' => 0, 'to_pay' => 1, 'paid' => 1])
        ->and($reponse->json('meta.kpis.to_pay'))->toBe(['amount' => ['amount' => 24000, 'currency' => 'EUR'], 'count' => 1])
        ->and($reponse->json('meta.kpis.spent.count'))->toBe(1)
        ->and($reponse->json('meta.kpis.recoverable.amount.amount'))->toBe(12000)
        ->and($reponse->json('meta.choices.suppliers'))->toHaveCount(1)
        ->and($reponse->json('meta.totals.amount.amount'))->toBe(48000);

    $this->getJson(H::url($scene['org'], '/expenses/overview?tab=to_pay'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.source', 'supplier_invoice')
        ->assertJsonPath('data.0.intervention.id', $intervention)
        ->assertJsonPath('data.0.supplier.id', $scene['supplier']->id)
        ->assertJsonPath('data.0.recoverable', null)
        ->assertJsonPath('data.0.outstanding.amount', 24000);
    $this->getJson(H::url($scene['org'], '/expenses/overview?q=ascenseurs&in=supplier'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.state', 'paid')
        ->assertJsonPath('data.0.recoverable.state', 'partial');
    $this->getJson(H::url($scene['org'], '/expenses/overview?settlement=paid_by_owner'))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.source', 'expense')
        ->assertJsonPath('data.0.settlement', 'paid_by_owner');
    $this->getJson(H::url($scene['org'], '/expenses/overview?settlement=cash'))->assertOk()->assertJsonCount(0, 'data');
    $this->getJson(H::url($scene['org'], '/expenses/overview?settlement=cheque'))->assertUnprocessable();
    expect(Intervention::query()->withoutGlobalScopes()->count())->toBe(1);
});

it('rend les décomptes d’un exercice avec KPI, onglets et soldes', function (): void {
    ['scene' => $scene, 'exercice' => $exercice] = E::calcule($this, 80000);
    H::comme($this, $scene['owner']);

    $this->getJson(H::url($scene['org'], '/statements/overview'))->assertOk()
        ->assertJsonPath('meta.year', 2026)
        ->assertJsonPath('meta.tabs', ['all' => 1, 'draft' => 1, 'sent' => 0, 'settled' => 0])
        ->assertJsonPath('meta.kpis.to_claim.amount.amount', 75000)
        ->assertJsonPath('meta.kpis.to_claim.count', 1)
        ->assertJsonPath('meta.kpis.to_refund.count', 0)
        ->assertJsonPath('data.0.provisions.amount', 5000)
        ->assertJsonPath('data.0.actual.amount', 80000)
        ->assertJsonPath('data.0.tenant.id', $scene['tenantParty']->id)
        ->assertJsonPath('data.0.unit.id', $scene['unit']->id);

    E::emettre($this, $scene, $exercice)->assertSuccessful();

    $this->getJson(H::url($scene['org'], '/statements/overview?year=2026&tab=sent&q='.$scene['unit']->reference))->assertOk()
        ->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.state', 'sent');
    foreach (['provisions', 'actual', 'balance'] as $tri) {
        $this->getJson(H::url($scene['org'], "/statements/overview?sort={$tri}&direction=desc"))->assertOk()->assertJsonCount(1, 'data');
    }

    $this->getJson(H::url($scene['org'], '/statements/overview?sort=autre'))->assertUnprocessable();
    $this->getJson(H::url($scene['org'], '/statements/overview?year=2025'))->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.years', [2026]);
});

it('refuse l’anonyme et les paramètres hors liste', function (string $chemin): void {
    $scene = H::autonome();
    $this->getJson(H::url($scene['org'], $chemin))->assertUnauthorized();
    H::comme($this, $scene['owner']);
    $this->getJson(H::url($scene['org'], $chemin.'?tab=autre'))->assertUnprocessable();
    $this->getJson(H::url($scene['org'], $chemin.'?property=abc'))->assertUnprocessable();
})->with(['/expenses/overview', '/statements/overview']);

it('refuse une autre organisation', function (string $chemin): void {
    $scene = H::autonome();
    $autre = H::agence();
    H::comme($this, $autre['owner']);
    $this->getJson(H::url($scene['org'], $chemin))->assertNotFound();
})->with(['/expenses/overview', '/statements/overview']);

it('lit les dépenses et les décomptes en un nombre de requêtes indépendant du nombre de lignes', function (): void {
    $scene = E::scene($this);
    H::comme($this, $scene['owner']);
    $compter = function (string $chemin) use ($scene): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(H::url($scene['org'], $chemin))->assertOk();
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };
    E::depense($this, $scene);
    $peu = $compter('/expenses/overview');

    foreach (range(1, 5) as $i) {
        E::depense($this, $scene, 1000 * $i);
    }

    expect($compter('/expenses/overview'))->toBe($peu);
});

it('lit les décomptes en un nombre de requêtes indépendant du nombre de baux', function (): void {
    $this->travelTo('2026-11-16');
    $compter = function (int $nombre): int {
        $scene = E::sceneVide();
        $lots = [$scene['unit'], ...array_map(fn () => E::lot($scene['org'], $scene['property']), range(2, max(2, $nombre)))];
        $parts = [];

        foreach ($lots as $lot) {
            E::bailSurLot($scene['org'], $lot, ['starts_on' => '2026-01-01']);
            $parts[] = ['unit_id' => $lot->id, 'weight' => 1];
        }

        H::comme($this, $scene['owner']);
        $cle = (string) E::cle($this, $scene, 'custom', ['shares' => $parts])->assertCreated()->json('data.id');
        E::calculer($this, $scene, E::exerciceAvecPoste($this, $scene, E::depense($this, $scene, 10000), 10000, ['key_id' => $cle]))->assertOk();
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(H::url($scene['org'], '/statements/overview?per_page=100'))->assertOk()->assertJsonCount(count($lots), 'data');
        $total = count(array_filter(DB::getQueryLog(), fn (array $r): bool => ! str_contains((string) $r['query'], 'from "properties"')));
        DB::disableQueryLog();

        return $total;
    };

    $peu = $compter(2);
    H::comme($this, H::autonome()['owner']);

    expect($compter(6))->toBe($peu);
});
