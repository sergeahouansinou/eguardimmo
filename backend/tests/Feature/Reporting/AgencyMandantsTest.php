<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Reporting\AgencyMandatesContext as A;

function scene(object $test): void
{
    ['org' => $test->org, 'bail' => $test->bail, 'lot' => $test->lot, 'mandant' => $test->mandant, 'mandat' => $test->mandat] = A::agence($test);
}

it('liste les mandants avec loyers, à reverser, dette, KPI et compteurs d\'onglets', function (): void {
    scene($this);

    $this->getJson(A::url($this->org, '/mandants'))->assertOk()
        ->assertJsonPath('data.0.mandant.display_name', 'Marc Chevalier')
        ->assertJsonPath('data.0.mandant.type', 'individual')
        ->assertJsonPath('data.0.state', 'active')
        ->assertJsonPath('data.0.mandate.reference', 'M-2026-00001')
        ->assertJsonPath('data.0.mandate.end_date', '2028-12-31')
        ->assertJsonPath('data.0.unit_count', 1)
        ->assertJsonPath('data.0.monthly_rent', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.0.payable', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.0.debt', ['amount' => 30000, 'currency' => 'EUR'])
        ->assertJsonPath('data.0.iban_last4', '4321')
        ->assertJsonPath('meta.total', 1)
        ->assertJsonPath('counts', ['all' => 1, 'active' => 1, 'renewal' => 0, 'no_iban' => 0, 'archived' => 0])
        ->assertJsonPath('kpis.mandants.total', 1)
        ->assertJsonPath('kpis.mandants.by_type.individual', 1)
        ->assertJsonPath('kpis.monthly_rent.unit_count', 1)
        ->assertJsonPath('kpis.payable.amount', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('kpis.payable.next_payout_on', '2026-12-05')
        ->assertJsonPath('kpis.renewals.count', 0);
});

it('classe par onglet, cherche et filtre côté serveur', function (): void {
    scene($this);
    $bientot = A::partie($this->org, 'Zoé', 'Bernard');
    A::mandat($this->org, M::lot($this->org), $bientot, ['reference' => 'M-2026-00002', 'ends_on' => '2027-01-16']);
    $ancien = A::partie($this->org, 'Paul', 'Ancien');
    A::mandat($this->org, M::lot($this->org), $ancien, ['reference' => 'M-2026-00003', 'status' => 'terminated', 'ends_on' => '2026-06-01']);
    $url = fn (string $requete): string => A::url($this->org, '/mandants?'.$requete);
    $noms = fn (string $requete): array => array_column(array_column($this->getJson($url($requete))->assertOk()->json('data'), 'mandant'), 'display_name');

    expect($this->getJson($url(''))->json('counts'))->toBe(['all' => 2, 'active' => 1, 'renewal' => 1, 'no_iban' => 1, 'archived' => 1])
        ->and($noms(''))->toBe(['Marc Chevalier', 'Zoé Bernard'])
        ->and($noms('view=renewal'))->toBe(['Zoé Bernard'])
        ->and($noms('view=no_iban'))->toBe(['Zoé Bernard'])
        ->and($noms('view=archived'))->toBe(['Paul Ancien'])
        ->and($noms('q=zoe'))->toBe(['Zoé Bernard'])
        ->and($noms('q=4321&search_in=iban'))->toBe(['Marc Chevalier'])
        ->and($noms('q=4321&search_in=name'))->toBe([])
        ->and($noms('with_debt=1'))->toBe(['Marc Chevalier'])
        ->and($noms('mandate_state=to_renew'))->toBe(['Zoé Bernard'])
        ->and($noms('end_to=2027-12-31'))->toBe(['Zoé Bernard'])
        ->and($noms('type=company'))->toBe([])
        ->and($noms('sort=name&direction=desc'))->toBe(['Zoé Bernard', 'Marc Chevalier'])
        ->and($noms('per_page=1&page=2'))->toBe(['Zoé Bernard']);

    $this->getJson($url(''))->assertJsonPath('kpis.renewals', ['count' => 1, 'before' => '2027-01-15']);
    $this->getJson($url('view=inconnue'))->assertUnprocessable()->assertJsonValidationErrors('view');
    $this->getJson($url('per_page=500'))->assertUnprocessable();
});

it('sert la fiche d\'un mandant : mois, impayé, lots, mandats', function (): void {
    scene($this);

    $this->getJson(A::url($this->org, "/mandants/{$this->mandant->id}"))->assertOk()
        ->assertJsonPath('data.mandant.since', '2025-12-15')
        ->assertJsonPath('data.mandant.iban_last4', '4321')
        ->assertJsonPath('data.counts', ['units' => 1, 'mandates' => 1, 'payouts' => 0, 'documents' => 0])
        ->assertJsonPath('data.month.month', '2026-11')
        ->assertJsonPath('data.month.collected', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.month.fees_estimate.net', ['amount' => 2800, 'currency' => 'EUR'])
        ->assertJsonPath('data.month.fees_estimate.total', ['amount' => 3360, 'currency' => 'EUR'])
        ->assertJsonPath('data.payable.amount', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.payable.next_payout_on', '2026-12-05')
        ->assertJsonPath('data.overdue.total', ['amount' => 30000, 'currency' => 'EUR'])
        ->assertJsonPath('data.overdue.items.0.installments', 1)
        ->assertJsonPath('data.units.0.state', 'debt')
        ->assertJsonPath('data.units.0.rent_total', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.units.0.collected', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.units.0.mandate.reference', 'M-2026-00001')
        ->assertJsonPath('data.mandates.0.fee.basis_points', 700)
        ->assertJsonPath('data.mandates.0.payout_day', 5)
        ->assertJsonPath('data.month.called', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.payouts', []);
});

it('répond sans montant à reverser quand les fonds des mandants ne sont pas actifs', function (): void {
    M::semer();
    $org = M::organisation();
    $mandant = A::partie($org, 'Ida', 'Sansfonds');
    A::mandat($org, M::lot($org), $mandant);
    $this->actingAs(L::titulaire($org));

    $this->getJson(A::url($org, '/mandants'))->assertOk()->assertJsonPath('data.0.payable', null)->assertJsonPath('kpis.payable.amount', null);
    $this->getJson(A::url($org, "/mandants/{$mandant->id}"))->assertOk()->assertJsonPath('data.payable', null)->assertJsonPath('data.month.fees_estimate', null);
});

it('refuse l\'anonyme, le non-membre, le bailleur et la ressource d\'une autre agence', function (): void {
    M::semer();
    $org = M::organisation();
    $autre = M::organisation();
    $mandant = A::partie($org, 'Ida', 'Roux');
    A::mandat($org, M::lot($org), $mandant);
    $sansMandat = A::partie($org, 'Sam', 'Libre');
    $url = A::url($org, '/mandants');

    $this->getJson($url)->assertUnauthorized();

    M::basculer($this, L::titulaire($autre));
    $this->getJson($url)->assertNotFound();
    $this->getJson(A::url($autre, "/mandants/{$mandant->id}"))->assertNotFound()->assertJsonPath('code', 'report_mandant_not_found');
    $this->getJson(A::url($autre, '/mandants'))->assertOk()->assertJsonPath('meta.total', 0);

    foreach ([MemberRole::Manager, MemberRole::Accountant] as $role) {
        M::basculer($this, M::membre($org, $role));
        $this->getJson($url)->assertOk();
    }

    $this->getJson(A::url($org, "/mandants/{$sansMandat->id}"))->assertNotFound();

    $bailleur = M::organisation(OrganizationKind::Individual);
    M::basculer($this, L::titulaire($bailleur));
    $this->getJson(A::url($bailleur, '/mandants'))->assertForbidden();
});

it('borne le nombre de requêtes de la liste quel que soit le nombre de mandants', function (): void {
    scene($this);
    $compter = function (): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(A::url($this->org, '/mandants'))->assertOk();
        DB::disableQueryLog();

        return count(DB::getQueryLog());
    };
    $compter();
    $un = $compter();

    foreach (['Ana', 'Bob', 'Cyr'] as $prenom) {
        A::mandat($this->org, M::lot($this->org), A::partie($this->org, $prenom, 'Test'));
    }

    expect($compter())->toBeLessThanOrEqual($un);
});
