<?php

declare(strict_types=1);

use App\Modules\Maintenance\Models\Intervention;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Charges\ChargesContext as H;
use Tests\Feature\Charges\ExercisesContext as E;
use Tests\Feature\Leases\LeasesContext as L;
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

it('fige compteurs, totaux, lignes et ordre des dépenses avec et sans dates', function (): void {
    M::preparer($this);
    $scene = M::agence();
    $scene['property'] = $scene['unit']->property_id;
    $intervention = M::travauxTermines($this, $scene);
    $facture = (string) M::facture($this, $scene, $intervention)->assertCreated()->json('data.id');
    H::comme($this, $scene['owner']);
    $this->travelTo('2026-11-25 10:00:00');
    $semer = fn (string $jour, int $ttc, int $recuperable, array $corps = []): string => (string) H::depense($this, $scene, [
        'document_on' => $jour, 'paid_on' => $jour, 'total_gross' => $ttc, 'tax_amount' => 0, 'recoverable_amount' => $recuperable,
        'recoverable_rubric' => $recuperable > 0 ? 'elevators' : null, ...$corps,
    ])->assertCreated()->json('data.id');
    $septembre = $semer('2026-09-10', 10000, 4000, ['payee_label' => 'Zinguerie Morel']);
    $octobre = $semer('2026-10-15', 30000, 0, ['settlement' => 'paid_by_owner', 'payee_label' => null, 'payee_party_id' => $scene['supplier']->id]);
    $novembre = $semer('2026-11-05', 24000, 24000, ['payee_label' => 'Élec Services', 'reference' => 'REF-CHERCHEE']);
    $aValider = $semer('2026-11-21', 7000, 7000, ['payee_label' => 'Menuiserie Roux']);
    L::dans($scene['org'], fn () => DB::table('expenses')->where('id', $aValider)->update(['status' => 'pending_approval']));
    H::comme($this, $scene['owner']);

    $lire = fn (string $requete = '') => $this->getJson(H::url($scene['org'], "/expenses/overview{$requete}"))->assertOk();
    $ids = fn (string $requete) => array_column($lire($requete)->json('data'), 'id');
    $eur = fn (int $montant): array => ['amount' => $montant, 'currency' => 'EUR'];
    $onglets = ['all' => 5, 'to_approve' => 1, 'to_pay' => 1, 'paid' => 3];
    $kpis = [
        'spent' => ['month' => '2026-11', 'amount' => $eur(24000), 'count' => 1],
        'to_pay' => ['amount' => $eur(24000), 'count' => 1],
        'to_approve' => ['amount' => $eur(7000), 'count' => 1],
        'recoverable' => ['month' => '2026-11', 'amount' => $eur(24000)],
    ];
    $tout = $lire();

    expect($tout->json('meta.tabs'))->toBe($onglets)
        ->and($tout->json('meta.kpis'))->toBe($kpis)
        ->and($tout->json('meta.total'))->toBe(5)
        ->and($tout->json('meta.totals.amount'))->toBe($eur(95000))
        ->and($tout->json('meta.choices.categories'))->toHaveCount(2)
        ->and($tout->json('meta.choices.properties'))->toHaveCount(1)
        ->and($tout->json('meta.choices.mandants'))->toHaveCount(1)
        ->and($tout->json('meta.choices.suppliers'))->toHaveCount(1)
        ->and(array_column($tout->json('data'), 'id'))->toBe([$aValider, $facture, $novembre, $octobre, $septembre])
        ->and(array_column($tout->json('data'), 'state'))->toBe(['to_approve', 'to_pay', 'paid', 'paid', 'paid']);

    $periode = $lire('?from=2026-10-15&to=2026-11-20');

    expect($periode->json('meta.tabs'))->toBe($onglets)
        ->and($periode->json('meta.kpis'))->toBe($kpis)
        ->and($periode->json('meta.choices'))->toBe($tout->json('meta.choices'))
        ->and($periode->json('meta.total'))->toBe(3)
        ->and($periode->json('meta.totals.amount'))->toBe($eur(78000))
        ->and(array_column($periode->json('data'), 'id'))->toBe([$facture, $novembre, $octobre])
        ->and($ids('?tab=paid&from=2026-09-10&to=2026-09-10'))->toBe([$septembre])
        ->and($ids('?tab=to_pay'))->toBe([$facture])
        ->and($ids('?tab=to_approve&to=2026-11-20'))->toBe([])
        ->and($ids('?settlement=paid_by_owner'))->toBe([$octobre])
        ->and($ids("?supplier={$scene['supplier']->id}"))->toBe([$facture, $octobre])
        ->and($ids("?mandant={$scene['mandant']->id}"))->toHaveCount(5)
        ->and($ids("?property={$scene['property']}&from=2026-11-01"))->toBe([$aValider, $facture, $novembre])
        ->and($ids('?category='.H::categorie()))->toBe([$aValider, $novembre, $octobre, $septembre])
        ->and($ids('?q=elec%20serv'))->toBe([$novembre])
        ->and($ids('?q=REF-CHERCHEE'))->toBe([$novembre])
        ->and($ids('?q=REF-CHERCHEE&in=supplier'))->toBe([])
        ->and($ids('?q='.urlencode($scene['unit']->reference).'&in=property&tab=paid'))->toHaveCount(3)
        ->and($ids('?sort=amount'))->toBe([$octobre, $novembre, $facture, $septembre, $aValider])
        ->and($ids('?sort=amount&direction=asc&per_page=2&page=2'))->toBe([$novembre, $facture])
        ->and($ids('?sort=date&direction=asc&per_page=2&page=2'))->toBe([$novembre, $facture])
        ->and($ids('?sort=supplier&per_page=100'))->toHaveCount(5)
        ->and($ids('?per_page=2&page=3'))->toBe([$septembre]);
});

it('ne laisse rien d’une autre organisation entrer dans la liste des dépenses', function (): void {
    M::preparer($this);
    $remplir = function (int $base, string $categorie, string $prefixe): array {
        $this->travelTo('2026-11-18 10:00:00');
        $scene = M::agence();
        $scene['property'] = $scene['unit']->property_id;
        $intervention = M::travauxTermines($this, $scene, $base);
        M::facture($this, $scene, $intervention, ['taxes' => [['tax_rate_key' => 'fr_vat_normal', 'base' => $base, 'tax' => intdiv($base, 5)]]])->assertCreated();
        $this->travelTo('2026-11-25 10:00:00');
        H::comme($this, $scene['owner']);
        $semer = fn (string $jour, int $ttc, array $corps = []): string => (string) H::depense($this, $scene, [
            'document_on' => $jour, 'paid_on' => $jour, 'total_gross' => $ttc, 'tax_amount' => 0, 'recoverable_amount' => intdiv($ttc, 2),
            'category_term_id' => H::categorie($categorie), 'payee_label' => "{$prefixe} services", ...$corps,
        ])->assertCreated()->json('data.id');
        $semer('2026-09-10', $base + 100);
        $semer('2026-11-05', $base + 200, ['settlement' => 'paid_by_owner', 'payee_label' => null, 'payee_party_id' => $scene['supplier']->id]);
        $aValider = $semer('2026-11-21', $base + 300);
        L::dans($scene['org'], fn () => DB::table('expenses')->where('id', $aValider)->update(['status' => 'pending_approval']));

        return $scene;
    };
    $scene = $remplir(20000, 'maintenance', 'Port');
    $lire = function () use ($scene): array {
        $this->travelTo('2026-11-25 10:00:00');
        H::comme($this, $scene['owner']);

        return array_map(fn (string $requete): array => $this->getJson(H::url($scene['org'], "/expenses/overview{$requete}"))->assertOk()->json(), [
            '', '?tab=to_approve', '?tab=to_pay', '?tab=paid', '?from=2026-11-01&to=2026-11-30',
            '?sort=amount', '?sort=supplier', '?q=services',
        ]);
    };
    $avant = $lire();
    $voisine = $remplir(33000, 'utilities', 'Voisine');

    expect($lire())->toBe($avant)
        ->and($avant[0]['meta']['tabs'])->toBe(['all' => 4, 'to_approve' => 1, 'to_pay' => 1, 'paid' => 2])
        ->and($avant[0]['meta']['choices']['suppliers'])->toHaveCount(1);

    H::comme($this, $voisine['owner']);
    $chez = $this->getJson(H::url($voisine['org'], '/expenses/overview'))->assertOk();

    expect($chez->json('meta.tabs'))->toBe($avant[0]['meta']['tabs'])
        ->and($chez->json('meta.totals'))->not->toBe($avant[0]['meta']['totals']);
});

it('ne laisse rien d’une autre organisation entrer dans la liste des décomptes', function (): void {
    ['scene' => $scene] = E::calcule($this, 80000);
    $lire = function () use ($scene): array {
        H::comme($this, $scene['owner']);

        return array_map(fn (string $requete): array => $this->getJson(H::url($scene['org'], "/statements/overview{$requete}"))->assertOk()->json(), [
            '', '?year=2026', '?tab=draft', '?tab=sent', '?sort=balance&direction=desc', '?q='.$scene['unit']->reference,
        ]);
    };
    $avant = $lire();
    ['scene' => $voisine, 'exercice' => $exercice] = E::calcule($this, 31000);
    E::emettre($this, $voisine, $exercice)->assertSuccessful();
    $ancienne = E::depense($this, $voisine, 9000, ['document_on' => '2025-03-10', 'paid_on' => '2025-03-12', 'service_from' => '2025-01-01', 'service_to' => '2026-01-01']);
    E::exerciceAvecPoste($this, $voisine, $ancienne, 9000, ['unit_id' => $voisine['unit']->id], ['period_start' => '2025-01-01', 'period_end' => '2026-01-01']);

    expect($lire())->toBe($avant)
        ->and($avant[0]['meta']['years'])->toBe([2026])
        ->and($avant[0]['meta']['kpis']['to_claim']['amount']['amount'])->toBe(75000);

    H::comme($this, $voisine['owner']);
    $chez = $this->getJson(H::url($voisine['org'], '/statements/overview?year=2026'))->assertOk();

    expect($chez->json('meta.years'))->toBe([2026, 2025])
        ->and($chez->json('meta.tabs.sent'))->toBe(1)
        ->and($chez->json('meta.kpis.to_claim.amount.amount'))->toBe(26000);
});
