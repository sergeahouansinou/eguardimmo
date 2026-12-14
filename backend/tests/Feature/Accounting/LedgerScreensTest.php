<?php

declare(strict_types=1);

require_once __DIR__.'/helpers.php';

use App\Modules\Accounting\Data\EntryData;
use App\Modules\Accounting\Data\LineData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\Journal;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\PublicApi\Ledger;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Money\Money;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-13 10:00:00'));
    $this->org = comptaOrganisation();
    $this->base = "/api/v1/org/{$this->org->id}/accounting";
    $this->roux = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Anaïs Roux']));
    $this->petit = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Louis Petit']));
    $this->bailRoux = (string) Str::uuid7();
    $this->bailPetit = (string) Str::uuid7();
    $roux = ['party' => $this->roux->id, 'lease' => $this->bailRoux];
    $petit = ['party' => $this->petit->id, 'lease' => $this->bailPetit];

    comptaPoster($this->org, comptaLoyer('ec:petit-sep', Money::EUR(51000), '2026-09-19', $petit));
    comptaPoster($this->org, comptaLoyer('ec:roux-oct', Money::EUR(45000), '2026-10-01', $roux));
    $this->reglement = comptaPoster($this->org, comptaPaiement('ec:roux-pay', Money::EUR(45000), '2026-10-02', $roux));
    comptaPoster($this->org, comptaLoyer('ec:roux-nov', Money::EUR(45000), '2026-11-01', $roux));
    comptaPoster($this->org, comptaLoyer('ec:petit-oct', Money::EUR(51000), '2026-10-19', $petit));
    comptaPoster($this->org, comptaLoyer('ec:xof', Money::XOF(150000), '2026-10-05', $roux));

    $this->compte = comptaDans($this->org, fn (): string => Account::query()->where('role', AccountRole::TenantReceivable)->firstOrFail()->id);
    $this->grandLivre = "/lines?currency=EUR&order=party&account={$this->compte}&from=2026-10-01&to=2026-11-30";
});

function ecRoutes(string $compte, string $bail): array
{
    return [
        '/lines?currency=EUR',
        '/ledger/summary?currency=EUR',
        "/accounts/{$compte}/parties?currency=EUR",
        "/leases/{$bail}/movements?currency=EUR&from=2026-10-01&to=2026-11-30",
    ];
}

it('exige une session : 401', function (): void {
    foreach (ecRoutes($this->compte, $this->bailRoux) as $route) {
        $this->getJson($this->base.$route)->assertUnauthorized();
    }
});

it('refuse le gestionnaire et le non-membre, accepte le comptable', function (): void {
    $etranger = comptaTitulaire(comptaOrganisation());
    $gestionnaire = comptaMembre($this->org, MemberRole::Manager);
    $comptable = comptaMembre($this->org, MemberRole::Accountant);

    foreach (ecRoutes($this->compte, $this->bailRoux) as $route) {
        $this->actingAs($etranger)->getJson($this->base.$route)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
        $this->actingAs($gestionnaire)->getJson($this->base.$route)->assertForbidden();
        $reponse = $this->actingAs($comptable)->getJson($this->base.$route)->assertOk();
        expect($reponse->headers->get('Cache-Control'))->toContain('no-store');
    }
});

it('ne montre jamais les écritures d\'une autre organisation', function (): void {
    $autre = comptaOrganisation();
    $base = "/api/v1/org/{$autre->id}/accounting";
    $titulaire = comptaTitulaire($autre);
    app()->forgetInstance(CurrentOrganization::class);

    $this->actingAs($titulaire)->getJson("{$base}/lines?currency=EUR")->assertOk()->assertJsonPath('meta.total', 0)->assertJsonPath('data.lines', []);
    $this->actingAs($titulaire)->getJson("{$base}/lines?currency=EUR&account={$this->compte}")->assertNotFound()->assertJsonPath('code', 'account_not_found');
    $this->actingAs($titulaire)->getJson("{$base}/accounts/{$this->compte}/parties?currency=EUR")->assertNotFound()->assertJsonPath('code', 'account_not_found');
    $this->actingAs($titulaire)->getJson("{$base}/ledger/summary?currency=EUR")->assertOk()->assertJsonPath('data.tenant_debts.amount.amount', 0)->assertJsonPath('data.unmatched.count', 0);
    $this->actingAs($titulaire)->getJson("{$base}/leases/{$this->bailRoux}/movements?currency=EUR&from=2026-10-01&to=2026-11-30")
        ->assertOk()->assertJsonPath('meta.total', 0)->assertJsonPath('data.summary.balance.amount', 0);
});

it('liste le journal du plus récent au plus ancien avec totaux, compteurs par journal et compte', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/lines?currency=EUR")->assertOk();

    expect($reponse->json('meta.total'))->toBe(10)
        ->and($reponse->json('meta.debit'))->toBe(['amount' => 237000, 'currency' => 'EUR'])
        ->and($reponse->json('meta.credit.amount'))->toBe(237000)
        ->and($reponse->json('meta.journals.rent'))->toBe(8)
        ->and($reponse->json('meta.journals.bank'))->toBe(2)
        ->and($reponse->json('meta.journals.purchases'))->toBe(0)
        ->and($reponse->json('data.groups'))->toBe([])
        ->and($reponse->json('data.lines.0.date'))->toBe('2026-11-01')
        ->and($reponse->json('data.lines.0.account.code'))->toBe('2000')
        ->and($reponse->json('data.lines.0.party.name'))->toBe('Anaïs Roux')
        ->and($reponse->json('data.lines.0.balance'))->toBeNull()
        ->and($reponse->json('data.lines.0.match'))->toBeNull();
});

it('pagine en base', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/lines?currency=EUR&per_page=4&page=3")->assertOk();

    expect($reponse->json('data.lines'))->toHaveCount(2)
        ->and($reponse->json('meta.total'))->toBe(10)
        ->and($reponse->json('meta.page'))->toBe(3)
        ->and($reponse->json('meta.per_page'))->toBe(4)
        ->and($reponse->json('meta.debit.amount'))->toBe(237000);
});

it('filtre par journal sans changer les compteurs, par sens, montant et période', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $lire = fn (string $filtre) => $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR&{$filtre}")->assertOk();

    $banque = $lire('journals[]=bank');
    expect($banque->json('meta.total'))->toBe(2)->and($banque->json('meta.journals.rent'))->toBe(8);

    expect($lire('journals[]=bank&journals[]=rent')->json('meta.total'))->toBe(10)
        ->and($lire('side=debit')->json('meta.credit.amount'))->toBe(0)
        ->and($lire('amount_min=50000')->json('meta.total'))->toBe(4)
        ->and($lire('amount_max=45000')->json('meta.total'))->toBe(6)
        ->and($lire('from=2026-10-02&to=2026-10-19')->json('meta.total'))->toBe(4)
        ->and($lire("lease={$this->bailPetit}")->json('meta.total'))->toBe(4)
        ->and($lire("party={$this->petit->id}")->json('meta.total'))->toBe(4);
});

it('recherche par tiers, montant, pièce, compte et libellé', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $total = fn (string $filtre): int => $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR&{$filtre}")->assertOk()->json('meta.total');
    $piece = $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR")->json('data.lines.0.reference');

    expect($total('q=petit&in=party'))->toBe(4)
        ->and($total('q=510,00'))->toBe(4)
        ->and($total('q=510.00&in=amount'))->toBe(4)
        ->and($total("q={$piece}&in=reference"))->toBe(2)
        ->and($total('q=banque&in=account'))->toBe(1)
        ->and($total('q=encaiss&in=label'))->toBe(2)
        ->and($total('q=%25&in=label'))->toBe(0)
        ->and($total('q=introuvable'))->toBe(0);
});

it('donne le grand livre par tiers avec solde progressif et totaux de groupe', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson($this->base.$this->grandLivre)->assertOk();

    expect(array_column($reponse->json('data.lines'), 'date'))->toBe(['2026-10-01', '2026-10-02', '2026-11-01', '2026-10-19'])
        ->and(array_map(fn (array $l): int => $l['balance']['amount'], $reponse->json('data.lines')))->toBe([45000, 0, 45000, 102000])
        ->and(array_map(fn (array $g): string => $g['party']['name'], $reponse->json('data.groups')))->toBe(['Anaïs Roux', 'Louis Petit'])
        ->and($reponse->json('data.groups.0.debit.amount'))->toBe(90000)
        ->and($reponse->json('data.groups.0.credit.amount'))->toBe(45000)
        ->and($reponse->json('data.groups.0.closing_balance.amount'))->toBe(45000)
        ->and($reponse->json('data.groups.0.lease_ids'))->toBe([$this->bailRoux])
        ->and($reponse->json('data.groups.1.opening_balance.amount'))->toBe(51000)
        ->and($reponse->json('data.groups.1.closing_balance.amount'))->toBe(102000)
        ->and($reponse->json('meta.debit.amount'))->toBe(141000);
});

it('garde le solde progressif et les totaux de groupe justes d\'une page à l\'autre et sous filtre', function (): void {
    $titulaire = comptaTitulaire($this->org);

    $page = $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre.'&per_page=2&page=2')->assertOk();
    expect(array_map(fn (array $l): int => $l['balance']['amount'], $page->json('data.lines')))->toBe([45000, 102000])
        ->and($page->json('data.groups.0.lines'))->toBe(3)
        ->and($page->json('data.groups.0.debit.amount'))->toBe(90000);

    $filtre = $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre.'&side=credit')->assertOk();
    expect($filtre->json('data.lines.0.balance.amount'))->toBe(0)
        ->and($filtre->json('data.groups.0.closing_balance.amount'))->toBe(45000);
});

it('ne garde que les comptes débiteurs et exige alors le compte', function (): void {
    $titulaire = comptaTitulaire($this->org);
    comptaPoster($this->org, comptaPaiement('ec:roux-nov-pay', Money::EUR(45000), '2026-11-05', ['party' => $this->roux->id, 'lease' => $this->bailRoux]));

    $reponse = $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre.'&debtors_only=1')->assertOk();
    expect(array_map(fn (array $g): string => $g['party']['name'], $reponse->json('data.groups')))->toBe(['Louis Petit']);

    $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR&debtors_only=1")->assertUnprocessable();
    $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR&order=party")->assertUnprocessable();
});

it('filtre les lignes non lettrées et affiche le code de lettrage', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $lignes = $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre)->json('data.lines');
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$lignes[0]['id'], $lignes[1]['id']]])->assertCreated();

    $lettrees = $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre.'&lettering=matched')->assertOk();
    expect(array_map(fn (array $l): string => $l['match']['code'], $lettrees->json('data.lines')))->toBe(['A', 'A']);

    $this->actingAs($titulaire)->getJson($this->base.$this->grandLivre.'&lettering=open')->assertOk()->assertJsonPath('meta.total', 2);
    $this->actingAs($titulaire)->getJson("{$this->base}/lines?currency=EUR&lettering=open&third_party=1")->assertOk()->assertJsonPath('meta.total', 3);
    $this->actingAs($titulaire)->getJson("{$this->base}/ledger/summary?currency=EUR")->assertOk()->assertJsonPath('data.unmatched.count', 3)->assertJsonPath('data.unmatched.since', '2026-09-19');
});

it('refuse des paramètres hors liste : 422', function (string $filtre): void {
    $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/lines?{$filtre}")->assertUnprocessable();
})->with(['', 'currency=ZZZ', 'currency=EUR&per_page=101', 'currency=EUR&journals[]=autre', 'currency=EUR&from=2026-10-02&to=2026-10-01', 'currency=EUR&order=statement', 'currency=EUR&in=secret']);

it('fait un nombre constant de requêtes quel que soit le nombre de lignes', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $routes = [$this->base.$this->grandLivre.'&per_page=100', "{$this->base}/lines?currency=EUR&per_page=100", "{$this->base}/accounts/{$this->compte}/parties?currency=EUR"];
    $mesure = function () use ($titulaire, $routes): array {
        return array_map(function (string $route) use ($titulaire): int {
            app()->forgetInstance(CurrentOrganization::class);
            DB::flushQueryLog();
            DB::enableQueryLog();
            $this->actingAs($titulaire)->getJson($route)->assertOk();
            DB::disableQueryLog();

            return count(DB::getQueryLog());
        }, $routes);
    };
    $mesure();
    $avant = $mesure();

    foreach (range(1, 8) as $i) {
        $partie = comptaDans($this->org, fn (): Party => Party::factory()->create());
        comptaPoster($this->org, comptaLoyer("ec:lot-{$i}", Money::EUR(1000), '2026-10-10', ['party' => $partie->id, 'lease' => (string) Str::uuid7()]));
    }

    expect($mesure())->toBe($avant);
});

it('résume les dettes débitrices et les soldes des comptes', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $resume = $this->actingAs($titulaire)->getJson("{$this->base}/ledger/summary?currency=EUR")->assertOk();

    expect($resume->json('data.as_of'))->toBe('2026-11-13')
        ->and($resume->json('data.tenant_debts'))->toBe(['amount' => ['amount' => 147000, 'currency' => 'EUR'], 'debtor_accounts' => 2])
        ->and($resume->json('data.bank.amount'))->toBe(45000)
        ->and($resume->json('data.trust_bank.amount'))->toBe(0)
        ->and($resume->json('data.owner_payable.amount'))->toBe(0);

    $this->actingAs($titulaire)->getJson("{$this->base}/ledger/summary?currency=EUR&as_of=2026-10-01")->assertOk()->assertJsonPath('data.tenant_debts.amount.amount', 96000);
});

it('liste les sous-comptes du plus gros solde au plus petit, avec recherche et filtre de solde', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $lire = fn (string $filtre = '') => $this->actingAs($titulaire)->getJson("{$this->base}/accounts/{$this->compte}/parties?currency=EUR{$filtre}")->assertOk();

    $tout = $lire();
    expect(array_map(fn (array $c): string => $c['party']['name'], $tout->json('data')))->toBe(['Louis Petit', 'Anaïs Roux'])
        ->and(array_map(fn (array $c): int => $c['balance']['amount'], $tout->json('data')))->toBe([102000, 45000])
        ->and($tout->json('meta.total'))->toBe(2)
        ->and($tout->json('meta.balance.amount'))->toBe(147000)
        ->and($lire('&q=roux')->json('data'))->toHaveCount(1)
        ->and($lire('&balance=credit')->json('meta.total'))->toBe(0)
        ->and($lire('&per_page=1&page=2')->json('data.0.party.name'))->toBe('Anaïs Roux');
});

it('ajoute la date d\'arrêté et les mouvements au plan comptable', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $compte = fn (string $filtre) => collect($this->actingAs($titulaire)->getJson("{$this->base}/accounts{$filtre}")->assertOk()->json('data'))->firstWhere('id', $this->compte);

    expect($compte('?as_of=2026-09-30')['balances'])->toContain(['amount' => 51000, 'currency' => 'EUR'])
        ->and($compte('?as_of=2026-09-30'))->not->toHaveKey('movements');

    $mouvements = collect($compte('?from=2026-10-01&as_of=2026-10-31')['movements'])->firstWhere('debit.currency', 'EUR');
    expect([$mouvements['opening_balance']['amount'], $mouvements['debit']['amount'], $mouvements['credit']['amount'], $mouvements['closing_balance']['amount']])
        ->toBe([51000, 96000, 45000, 102000]);

    $this->actingAs($titulaire)->getJson("{$this->base}/accounts?as_of=2026-10-01&from=2026-10-02")->assertUnprocessable();
});

it('pagine le compte d\'un bail avec le solde progressif et le résumé depuis l\'entrée', function (): void {
    $titulaire = comptaTitulaire($this->org);
    comptaPoster($this->org, new EntryData(Journal::Deposits, CarbonImmutable::parse('2026-10-03'), 'Dépôt de garantie', SourceType::Deposit, (string) Str::uuid7(), 'ec:depot', [
        LineData::debit(AccountRole::Bank, Money::EUR(90000)),
        LineData::credit(AccountRole::SecurityDeposits, Money::EUR(90000), $this->bailRoux, $this->roux->id),
    ]));
    $url = "{$this->base}/leases/{$this->bailRoux}/movements?currency=EUR&from=2026-10-02&to=2026-11-30";

    $reponse = $this->actingAs($titulaire)->getJson($url)->assertOk();
    expect($reponse->json('data.opening_balance.amount'))->toBe(45000)
        ->and($reponse->json('data.closing_balance.amount'))->toBe(45000)
        ->and($reponse->json('data.debit.amount'))->toBe(45000)
        ->and($reponse->json('data.credit.amount'))->toBe(45000)
        ->and(array_map(fn (array $l): int => $l['balance']['amount'], $reponse->json('data.lines')))->toBe([0, 45000])
        ->and($reponse->json('meta.total'))->toBe(2)
        ->and($reponse->json('data.summary.balance.amount'))->toBe(45000)
        ->and($reponse->json('data.summary.called.amount'))->toBe(90000)
        ->and($reponse->json('data.summary.paid.amount'))->toBe(45000)
        ->and($reponse->json('data.summary.deposit_held.amount'))->toBe(90000)
        ->and($reponse->json('data.summary.last_payment_on'))->toBe('2026-10-02');

    $page = $this->actingAs($titulaire)->getJson("{$url}&per_page=1&page=2")->assertOk();
    expect($page->json('data.lines.0.balance.amount'))->toBe(45000)->and($page->json('meta.total'))->toBe(2);

    $this->actingAs($titulaire)->getJson("{$url}&movement=credit")->assertOk()->assertJsonPath('meta.total', 1)->assertJsonPath('data.lines.0.balance.amount', 0);
    $this->actingAs($titulaire)->getJson("{$this->base}/leases/{$this->bailRoux}/movements?currency=EUR")->assertUnprocessable();
});

it('retire un règlement annulé du total réglé sans fausser l\'appelé', function (): void {
    comptaDans($this->org, fn () => DB::transaction(fn () => app(Ledger::class)->reverse($this->reglement->id, CarbonImmutable::parse('2026-10-03'))));

    $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/leases/{$this->bailRoux}/movements?currency=EUR&from=2026-10-01&to=2026-11-30")
        ->assertOk()
        ->assertJsonPath('data.summary.paid.amount', 0)
        ->assertJsonPath('data.summary.called.amount', 90000)
        ->assertJsonPath('data.summary.balance.amount', 90000);
});
