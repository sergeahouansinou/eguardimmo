<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\OwnerFunds\OwnerFundsContext as F;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\AgencyMandatesContext as A;
use Tests\Feature\Reporting\ReportingContext as R;

function installerFonds(object $test): void
{
    ['org' => $test->org, 'bail' => $test->bail, 'lot' => $test->lot, 'mandant' => $test->mandant, 'mandat' => $test->mandat] = A::agence($test);
    config(['reporting.gotenberg.url' => 'http://gotenberg.test']);
}

function fonds(object $test, string $chemin): string
{
    return A::url($test->org, '/funds'.$chemin);
}

/**
 * @return array{amount: int, currency: string}
 */
function euros(int $centimes): array
{
    return ['amount' => $centimes, 'currency' => 'EUR'];
}

it('liste les reversements du mois par mandant avec encaissé, honoraires, solde et impayés', function (): void {
    installerFonds($this);

    $r = $this->getJson(fonds($this, '/payouts?month=2026-11'))->assertOk()
        ->assertJsonPath('data.available', true)
        ->assertJsonPath('data.rows.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('data.rows.0.mandates.0.reference', 'M-2026-00001')
        ->assertJsonPath('data.rows.0.unit_count', 1)
        ->assertJsonPath('data.rows.0.collected', euros(40000))
        ->assertJsonPath('data.rows.0.bank_last4', '4321')
        ->assertJsonPath('data.rows.0.state', 'to_pay')
        ->assertJsonPath('data.rows.0.scheduled_on', '2026-12-05')
        ->assertJsonPath('data.kpis.to_pay.mandants', 1)
        ->assertJsonPath('data.kpis.last_run', null)
        ->assertJsonPath('data.unpaid.unit_count', 1)
        ->assertJsonPath('data.unpaid.installments', 1)
        ->assertJsonPath('data.unpaid.amount', euros(30000))
        ->assertJsonPath('data.unpaid.units.0.id', $this->lot->id)
        ->assertJsonPath('data.counts', ['to_pay' => 1, 'paid' => 0, 'blocked' => 0]);

    expect($r->json('data.rows.0.fees.amount'))->toBe(3360)
        ->and($r->json('data.rows.0.payable.amount'))->toBe(40000)
        ->and($r->json('data.totals.collected.amount'))->toBe(40000);

    $this->getJson(fonds($this, '/payouts?month=2026-13'))->assertUnprocessable()->assertJsonValidationErrors('month');
});

it('marque bloqué un mandant sous retenue totale et compte la quittance du loyer soldé', function (): void {
    installerFonds($this);
    F::envoyer($this, 'POST', F::url($this->org, '/holds'), ['mandant_party_id' => $this->mandant->id, 'kind' => 'full', 'reason' => 'dispute'])->assertSuccessful();

    $this->getJson(fonds($this, '/payouts?month=2026-11'))->assertOk()
        ->assertJsonPath('data.rows.0.state', 'blocked')
        ->assertJsonPath('data.rows.0.blocked_reason', 'active_hold')
        ->assertJsonPath('data.counts', ['to_pay' => 0, 'paid' => 0, 'blocked' => 1]);

    C::payer($this, $this->org, $this->bail, 30000)->assertCreated();

    $this->getJson(R::url($this->org, '/management-reports/overview?from=2026-11-01&to=2026-11-30'))->assertOk()->assertJsonPath('data.rows.0.receipts_count', 1);
});

it('détaille le reversement d\'un mandant : par lot, calcul et bénéficiaire', function (): void {
    installerFonds($this);

    $this->getJson(fonds($this, "/payouts/mandants/{$this->mandant->id}?month=2026-11"))->assertOk()
        ->assertJsonPath('data.unit_count', 1)
        ->assertJsonPath('data.units.0.unit.id', $this->lot->id)
        ->assertJsonPath('data.units.0.called', euros(70000))
        ->assertJsonPath('data.units.0.collected', euros(40000))
        ->assertJsonPath('data.units.0.fees_net', euros(2800))
        ->assertJsonPath('data.units.0.fees_tax', euros(560))
        ->assertJsonPath('data.units.0.net', euros(36640))
        ->assertJsonPath('data.units.0.fees_on_uncollected', euros(2520))
        ->assertJsonPath('data.calculation.collected', euros(40000))
        ->assertJsonPath('data.calculation.works', euros(0))
        ->assertJsonPath('data.calculation.net', euros(36640))
        ->assertJsonPath('data.beneficiary', ['name' => 'Marc Chevalier', 'bank_last4' => '4321'])
        ->assertJsonPath('data.previous', ['total' => 0, 'items' => []])
        ->assertJsonPath('data.report', null);
});

it('résume un lot, ses contrôles et ses fonds, puis alimente l\'historique après exécution', function (): void {
    installerFonds($this);
    F::encaisserEtCloturer($this, $this->org, $this->bail, 30000);
    $ids = F::lotValide($this);

    $r = $this->getJson(fonds($this, "/payouts/batches/{$ids['batch']}"))->assertOk()
        ->assertJsonPath('data.batch.status', 'validated')
        ->assertJsonPath('data.funds.month', '2026-12')
        ->assertJsonPath('data.items.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('data.items.0.bank_last4', '4321')
        ->assertJsonPath('data.counts', ['transfers' => 1, 'mandants' => 1, 'units' => 1])
        ->assertJsonPath('data.controls.bank_accounts', ['ok' => 1, 'total' => 1])
        ->assertJsonPath('data.controls.mandates', ['in_force' => 1, 'total' => 1, 'to_renew' => 0])
        ->assertJsonPath('data.controls.funds.covered', true);

    expect($r->json('data.items.0.label'))->toBe('Reversement '.$r->json('data.batch.number'))
        ->and($r->json('data.totals.net.amount'))->toBe($r->json('data.items.0.net.amount'))->toBeGreaterThan(0)
        ->and($r->json('data.totals.fees_settled.amount'))->toBeGreaterThan(0);

    $this->getJson(fonds($this, "/payouts/batches/{$ids['batch']}?month=2026-11"))->assertOk()
        ->assertJsonPath('data.funds.month', '2026-11')
        ->assertJsonPath('data.funds.collected', euros(70000));
    $this->getJson(fonds($this, '/payouts?month=2026-11'))->assertOk()->assertJsonPath('data.rows.0.state', 'pending')->assertJsonPath('data.rows.0.batch_id', $ids['batch']);
    F::executer($this, $ids)->assertOk();

    $this->getJson(fonds($this, '/payouts/history'))->assertOk()
        ->assertJsonPath('data.0.id', $ids['item'])
        ->assertJsonPath('data.0.status', 'paid')
        ->assertJsonPath('data.0.executed_on', '2026-12-10')
        ->assertJsonPath('data.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('meta.next_cursor', null);
    $this->getJson(fonds($this, '/payouts?month=2026-11'))->assertOk()
        ->assertJsonPath('data.kpis.last_run.transfers', 1)
        ->assertJsonPath('data.kpis.last_run.executed_on', '2026-12-10')
        ->assertJsonPath('data.counts.paid', 1);
    $this->getJson(fonds($this, "/payouts/mandants/{$this->mandant->id}?month=2026-11"))->assertOk()->assertJsonPath('data.previous.total', 1);
    $this->getJson(fonds($this, '/payouts/history?cursor=xx'))->assertUnprocessable();
});

it('sert les honoraires du mois et de l\'année par mandat avec le barème appliqué', function (): void {
    installerFonds($this);

    $this->getJson(fonds($this, '/fees?month=2026-11'))->assertOk()
        ->assertJsonPath('data.rows.0.mandate.reference', 'M-2026-00001')
        ->assertJsonPath('data.rows.0.term.basis_points', 700)
        ->assertJsonPath('data.rows.0.called', euros(70000))
        ->assertJsonPath('data.rows.0.last_month_called', euros(70000))
        ->assertJsonPath('data.rows.0.collected', euros(40000))
        ->assertJsonPath('data.rows.0.fees', euros(3360))
        ->assertJsonPath('data.rows.0.fees_on_uncollected', euros(2520))
        ->assertJsonPath('data.rows.0.source', 'estimate')
        ->assertJsonPath('data.totals.mandants', 1)
        ->assertJsonPath('data.totals.units', 1)
        ->assertJsonPath('data.totals.uncollected_units', 1)
        ->assertJsonPath('data.tax_rate_pcm', 20000)
        ->assertJsonPath('data.schedule.matching', 1)
        ->assertJsonPath('data.schedule.total', 1);

    $this->getJson(fonds($this, '/fees?year=2026'))->assertOk()->assertJsonPath('data.from', '2026-01-01')->assertJsonPath('data.totals.collected', euros(40000));
    $this->getJson(fonds($this, '/fees?year=2026&month=2026-11'))->assertUnprocessable();
});

it('sert les fonds détenus par mandant et par bail avec le rapprochement et la garantie', function (): void {
    installerFonds($this);
    A::depot($this->org, $this->bail, 65000);

    $this->getJson(fonds($this, '/trust'))->assertOk()
        ->assertJsonPath('data.rows.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('data.rows.0.payable', euros(40000))
        ->assertJsonPath('data.rows.0.deposits', euros(65000))
        ->assertJsonPath('data.rows.0.total', euros(105000))
        ->assertJsonPath('data.rows.0.last_movement_on', '2026-11-16')
        ->assertJsonPath('data.kpis.held', euros(105000))
        ->assertJsonPath('data.kpis.deposits', ['amount' => euros(65000), 'lease_count' => 1])
        ->assertJsonPath('data.counts', ['mandants' => 1, 'leases' => 1])
        ->assertJsonPath('data.totals.total', euros(105000));

    $this->getJson(fonds($this, '/trust?group=lease'))->assertOk()
        ->assertJsonPath('data.rows.0.lease.id', $this->bail->id)
        ->assertJsonPath('data.rows.0.units.0.id', $this->lot->id)
        ->assertJsonPath('data.rows.0.deposits', euros(65000))
        ->assertJsonPath('data.rows.0.last_movement_on', '2026-11-01');

    $this->getJson(fonds($this, '/trust?as_of=2027-01-01'))->assertUnprocessable()->assertJsonValidationErrors('as_of');
});

it('déroule les étapes de clôture avec leurs faits sans rien clore', function (): void {
    installerFonds($this);

    $r = $this->getJson(fonds($this, '/closing?month=2026-11'))->assertOk()
        ->assertJsonPath('data.month', '2026-11')
        ->assertJsonPath('data.closed', false)
        ->assertJsonPath('data.ended', false)
        ->assertJsonPath('data.progress.total', 8);
    $etapes = collect($r->json('data.steps'))->keyBy('key');

    expect($etapes->keys()->all())->toBe(['rents_called', 'fees_computed', 'collections_reconciled', 'arrears_followed', 'reports_generated', 'payouts_prepared', 'funds_checked', 'period_locked'])
        ->and($etapes['rents_called']['facts']['installments'])->toBe(1)
        ->and($etapes['rents_called']['facts']['amount'])->toBe(euros(70000))
        ->and($etapes['fees_computed']['facts']['fees'])->toBe(euros(3360))
        ->and($etapes['arrears_followed']['facts'])->toMatchArray(['tenants_late' => 1, 'leases_without_case' => 1, 'recovery_cases' => 0, 'formal_notices' => 0])
        ->and($etapes['reports_generated']['facts']['to_generate'])->toBe(1)
        ->and($etapes['payouts_prepared']['facts']['to_prepare'])->toBe(1)
        ->and($etapes['period_locked']['done'])->toBeFalse()
        ->and(DB::table('accounting_periods')->count())->toBe(0);

    $this->getJson(fonds($this, '/closing'))->assertOk()->assertJsonPath('data.month', '2026-11');
});

it('liste les comptes rendus d\'une période, à générer puis générés, avec quittances et pièces du compte rendu', function (): void {
    installerFonds($this);
    $url = R::url($this->org, '/management-reports/overview?from=2026-11-01&to=2026-11-30');

    $this->getJson($url)->assertOk()
        ->assertJsonPath('data.rows.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('data.rows.0.status', 'to_generate')
        ->assertJsonPath('data.rows.0.report', null)
        ->assertJsonPath('data.rows.0.source', 'ledger')
        ->assertJsonPath('data.rows.0.collected', euros(40000))
        ->assertJsonPath('data.rows.0.fees', euros(3360))
        ->assertJsonPath('data.rows.0.net', euros(36640))
        ->assertJsonPath('data.rows.0.last_sent', null)
        ->assertJsonPath('data.counts.to_generate', 1)
        ->assertJsonPath('data.kpis.last_send', null)
        ->assertJsonPath('data.kpis.next_send', ['date' => '2026-12-05', 'source' => 'payout_day']);

    $this->travelTo(CarbonImmutable::parse('2026-12-10 10:00:00'));

    foreach (F::moisAClore($this->org) as $mois) {
        F::envoyer($this, 'POST', "/api/v1/org/{$this->org->id}/accounting/periods/close", ['month' => $mois])->assertSuccessful();
    }

    $this->getJson(fonds($this, '/closing?month=2026-11'))->assertOk()
        ->assertJsonPath('data.closed', true)
        ->assertJsonPath('data.blockers', [])
        ->assertJsonPath('data.steps.7.done', true)
        ->assertJsonPath('data.closed_through', '2026-11-30');
    $id = R::rapport($this);

    $this->getJson($url)->assertOk()
        ->assertJsonPath('data.rows.0.status', 'generated')
        ->assertJsonPath('data.rows.0.report.id', $id)
        ->assertJsonPath('data.rows.0.source', 'report')
        ->assertJsonPath('data.rows.0.collected', euros(40000))
        ->assertJsonPath('data.counts.generated', 1);
    $this->getJson(R::url($this->org, "/management-reports/{$id}"))->assertOk()->assertJsonStructure(['data' => ['lines', 'units', 'receipts', 'recovery_cases']]);

    R::publier($this, $id)->assertOk();

    $this->getJson($url)->assertOk()
        ->assertJsonPath('data.rows.0.status', 'published')
        ->assertJsonPath('data.rows.0.last_sent.period_start', '2026-11-01')
        ->assertJsonPath('data.counts.sent_total', 1)
        ->assertJsonPath('data.kpis.last_send.reports', 1)
        ->assertJsonPath('data.kpis.last_send.read', 0);

    $this->getJson(R::url($this->org, '/management-reports/overview?from=2025-01-01&to=2026-11-30'))->assertUnprocessable()->assertJsonValidationErrors('to');
    $this->getJson(R::url($this->org, '/management-reports/overview?from=2026-11-01'))->assertUnprocessable();
});

it('borne le nombre de requêtes des listes quel que soit le nombre de mandants', function (): void {
    installerFonds($this);
    A::depot($this->org, $this->bail, 65000);
    $compter = function (string $chemin): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(A::url($this->org, $chemin))->assertOk();
        DB::disableQueryLog();

        return count(DB::getQueryLog());
    };
    $chemins = ['/funds/payouts', '/funds/fees', '/funds/trust', '/funds/trust?group=lease', '/funds/closing', '/management-reports/overview?from=2026-11-01&to=2026-11-30'];
    $encaisser = function (string $prenom): void {
        ['bail' => $bail, 'lot' => $lot] = C::bail($this->org, ['starts_on' => '2026-11-01']);
        A::mandat($this->org, $lot, A::partie($this->org, $prenom, 'Test'));
        C::emises($this->org, $bail, $this);
        C::payer($this, $this->org, $bail, 40000)->assertCreated();
        A::depot($this->org, $bail, 65000);
    };
    $encaisser('Ana');
    array_map($compter, $chemins);
    $deux = array_map($compter, $chemins);

    foreach (['Bob', 'Cyr', 'Dan'] as $prenom) {
        $encaisser($prenom);
    }

    foreach (array_map($compter, $chemins) as $i => $requetes) {
        expect($requetes)->toBeLessThanOrEqual($deux[$i], $chemins[$i]);
    }

    $this->getJson(fonds($this, '/payouts'))->assertJsonCount(5, 'data.rows');
});

it('cloisonne les écrans de fonds par agence, rôle et authentification', function (): void {
    M::semer();
    $org = M::organisation();
    $autre = M::organisation();
    $mandant = A::partie($org, 'Ida', 'Roux');
    A::mandat($org, M::lot($org), $mandant);
    $lot = (string) Str::uuid7();
    $chemins = ['/funds/payouts', '/funds/payouts/history', "/funds/payouts/mandants/{$mandant->id}", "/funds/payouts/batches/{$lot}", '/funds/fees', '/funds/trust', '/funds/closing', '/management-reports/overview'];

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($org, $chemin))->assertUnauthorized();
    }

    M::basculer($this, LeasesContext::titulaire($autre));

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($org, $chemin))->assertNotFound();
    }

    $this->getJson(A::url($autre, "/funds/payouts/mandants/{$mandant->id}"))->assertNotFound()->assertJsonPath('code', 'report_mandant_not_found');
    $this->getJson(A::url($autre, "/funds/payouts/batches/{$lot}"))->assertNotFound()->assertJsonPath('code', 'payout_batch_not_found');
    $this->getJson(A::url($autre, '/funds/payouts'))->assertOk()->assertJsonPath('data.rows', []);
    $this->getJson(A::url($autre, '/funds/fees'))->assertOk()->assertJsonPath('data.rows', []);

    $bailleur = M::organisation(OrganizationKind::Individual);
    M::basculer($this, LeasesContext::titulaire($bailleur));

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($bailleur, $chemin))->assertForbidden();
    }

    M::basculer($this, M::membre($org, MemberRole::Accountant));
    $this->getJson(A::url($org, '/funds/payouts'))->assertOk()->assertJsonPath('data.available', false);
    CarbonImmutable::setTestNow();
});
