<?php

declare(strict_types=1);

use App\Modules\Mandates\Models\Mandate;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Documents\DocumentsContext;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\OwnerFunds\OwnerFundsContext as F;
use Tests\Feature\Reporting\AgencyMandatesContext as A;

function confier(object $test): void
{
    ['org' => $test->org, 'bail' => $test->bail, 'lot' => $test->lot, 'mandant' => $test->mandant, 'mandat' => $test->mandat] = A::agence($test);
}

it('liste les mandats avec biens, barème, échéance, KPI et onglets', function (): void {
    confier($this);
    $bientot = A::partie($this->org, 'Zoé', 'Bernard');
    A::mandat($this->org, M::lot($this->org), $bientot, ['reference' => 'M-2026-00002', 'ends_on' => '2027-01-16']);
    A::mandat($this->org, M::lot($this->org), $bientot, ['reference' => 'M-2026-00003', 'status' => 'terminated', 'ends_on' => '2026-06-01']);
    M::mandat($this->org, M::lot($this->org), $bientot, ['reference' => 'M-2026-00004']);
    $url = fn (string $requete): string => A::url($this->org, '/mandates?'.$requete);
    $refs = fn (string $requete): array => array_column($this->getJson($url($requete))->assertOk()->json('data'), 'reference');

    $this->getJson($url(''))->assertOk()
        ->assertJsonPath('counts', ['all' => 4, 'active' => 2, 'renewal' => 1, 'ended' => 1, 'draft' => 1])
        ->assertJsonPath('data.0.unit_count', 1)
        ->assertJsonPath('data.0.fee.basis_points', 700)
        ->assertJsonPath('data.0.payout_day', 5)
        ->assertJsonPath('data.0.monthly_rent', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.1.state', 'to_renew')
        ->assertJsonPath('data.1.end_date', '2027-01-15')
        ->assertJsonPath('kpis.active', ['count' => 2, 'unit_count' => 2])
        ->assertJsonPath('kpis.fee.uniform', true)
        ->assertJsonPath('kpis.fee.value.basis_points', 700)
        ->assertJsonPath('kpis.renewals.count', 1)
        ->assertJsonPath('kpis.renewals.items.0.reference', 'M-2026-00002');

    expect($refs('view=active'))->toBe(['M-2026-00001', 'M-2026-00002'])
        ->and($refs('view=renewal'))->toBe(['M-2026-00002'])
        ->and($refs('view=ended'))->toBe(['M-2026-00003'])
        ->and($refs('view=draft'))->toBe(['M-2026-00004'])
        ->and($refs('q=chevalier'))->toBe(['M-2026-00001'])
        ->and($refs('q=00003&search_in=reference'))->toBe(['M-2026-00003'])
        ->and($refs('mandant='.$this->mandant->id))->toBe(['M-2026-00001'])
        ->and($refs('end_from=2027-01-01&end_to=2027-12-31'))->toBe(['M-2026-00002'])
        ->and($refs('sort=end_date&view=active'))->toBe(['M-2026-00002', 'M-2026-00001']);

    $this->getJson($url('view=autre'))->assertUnprocessable();
});

it('sert la fiche d\'un mandat : loyers gérés, lots, pièces et historique', function (): void {
    confier($this);
    $fichier = M::pieceSignee($this->org, $this->mandat);
    L::dans($this->org, fn () => Mandate::query()->whereKey($this->mandat->id)->update(['signed_file_id' => $fichier]));

    $this->getJson(A::url($this->org, "/mandates/{$this->mandat->id}"))->assertOk()
        ->assertJsonPath('data.mandate.monthly_rent', ['amount' => 70000, 'currency' => 'EUR'])
        ->assertJsonPath('data.mandate.months_remaining', 25)
        ->assertJsonPath('data.mandant.iban_last4', '4321')
        ->assertJsonPath('data.mandant.payable.amount', ['amount' => 40000, 'currency' => 'EUR'])
        ->assertJsonPath('data.agency.guarantee_provider', 'Galian')
        ->assertJsonPath('data.units.0.lease.id', $this->bail->id)
        ->assertJsonPath('data.counts', ['units' => 1, 'payouts' => 0, 'documents' => 1, 'history' => 1])
        ->assertJsonPath('data.documents.0.kind', 'signed_mandate')
        ->assertJsonPath('data.documents.0.file_id', $fichier)
        ->assertJsonPath('data.history.0.type', 'signed');
});

it('montre les reversements exécutés au mandant sur la fiche et l\'historique', function (): void {
    confier($this);
    F::encaisserEtCloturer($this, $this->org, $this->bail, 30000);
    $ids = F::lotValide($this);
    F::executer($this, $ids)->assertOk();

    $fiche = $this->getJson(A::url($this->org, "/mandates/{$this->mandat->id}"))->assertOk()
        ->assertJsonPath('data.counts.payouts', 1)
        ->assertJsonPath('data.payouts.0.status', 'paid')
        ->assertJsonPath('data.payouts.0.executed_on', '2026-12-10')
        ->assertJsonPath('data.history.0.type', 'payout_executed');

    expect($fiche->json('data.history.0.amount.amount'))->toBe($fiche->json('data.payouts.0.net.amount'))->toBeGreaterThan(0);

    $this->getJson(A::url($this->org, "/mandants/{$this->mandant->id}"))->assertOk()
        ->assertJsonPath('data.counts.payouts', 1)
        ->assertJsonPath('data.payouts.0.id', $ids['item']);
});

it('mesure les conséquences d\'une résiliation sans rien écrire', function (): void {
    confier($this);
    A::depot($this->org, $this->bail, 65000);
    $url = A::url($this->org, "/mandates/{$this->mandat->id}/termination-preview");

    $this->getJson($url)->assertOk()
        ->assertJsonPath('data.notice_months', 3)
        ->assertJsonPath('data.notice_given_on', '2026-11-16')
        ->assertJsonPath('data.earliest_effective_on', '2027-02-15')
        ->assertJsonPath('data.effective_on', '2027-02-15')
        ->assertJsonPath('data.fees_due_until', '2027-02-15')
        ->assertJsonPath('data.final_payout_on', '2027-03-05')
        ->assertJsonPath('data.leases.0.id', $this->bail->id)
        ->assertJsonPath('data.leases.0.overdue', ['amount' => 30000, 'currency' => 'EUR'])
        ->assertJsonPath('data.leases.0.deposit_held', ['amount' => 65000, 'currency' => 'EUR'])
        ->assertJsonPath('data.totals.lease_count', 1)
        ->assertJsonPath('data.totals.deposits_held', ['amount' => 65000, 'currency' => 'EUR'])
        ->assertJsonPath('data.payable', ['amount' => 40000, 'currency' => 'EUR']);

    $this->getJson($url.'?effective_on=2027-03-31')->assertOk()->assertJsonPath('data.final_payout_on', '2027-04-05');
    $this->getJson($url.'?effective_on=2026-01-01')->assertUnprocessable()->assertJsonValidationErrors('effective_on');
    $this->getJson($url.'?notice_given_on=2027-01-01')->assertUnprocessable()->assertJsonValidationErrors('notice_given_on');

    expect(L::dans($this->org, fn () => Mandate::query()->findOrFail($this->mandat->id)->status->value))->toBe('active');
});

it('refuse l\'aperçu d\'un mandat qui n\'est pas en cours', function (): void {
    M::semer();
    $org = M::organisation();
    $brouillon = M::mandat($org, M::lot($org), A::partie($org, 'Ida', 'Roux'));
    $this->actingAs(L::titulaire($org));

    $this->getJson(A::url($org, "/mandates/{$brouillon->id}/termination-preview"))->assertConflict()->assertJsonPath('code', 'mandate_not_running');
});

it('cloisonne les mandats par agence et par authentification', function (): void {
    M::semer();
    $org = M::organisation();
    $autre = M::organisation();
    $mandat = A::mandat($org, M::lot($org), A::partie($org, 'Ida', 'Roux'));
    $chemins = ['/mandates', "/mandates/{$mandat->id}", "/mandates/{$mandat->id}/termination-preview"];

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($org, $chemin))->assertUnauthorized();
    }

    M::basculer($this, L::titulaire($autre));

    foreach ($chemins as $chemin) {
        $this->getJson(A::url($org, $chemin))->assertNotFound();
    }

    $this->getJson(A::url($autre, "/mandates/{$mandat->id}"))->assertNotFound()->assertJsonPath('code', 'mandate_not_found');
    $this->getJson(A::url($autre, "/mandates/{$mandat->id}/termination-preview"))->assertNotFound();
    $this->getJson(A::url($autre, '/mandates'))->assertOk()->assertJsonPath('meta.total', 0);

    M::basculer($this, M::membre($org, MemberRole::Accountant));
    $this->getJson(A::url($org, "/mandates/{$mandat->id}"))->assertOk();
});

it('borne le nombre de requêtes de la liste et de la fiche', function (): void {
    confier($this);
    $compter = function (string $chemin): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(A::url($this->org, $chemin))->assertOk();
        DB::disableQueryLog();

        return count(DB::getQueryLog());
    };
    $compter('/mandates');
    $liste = $compter('/mandates');
    $fiche = $compter("/mandates/{$this->mandat->id}");

    foreach (['Ana', 'Bob', 'Cyr'] as $prenom) {
        A::mandat($this->org, M::lot($this->org), A::partie($this->org, $prenom, 'Test'));
    }

    expect($compter('/mandates'))->toBeLessThanOrEqual($liste)
        ->and($compter("/mandates/{$this->mandat->id}"))->toBeLessThanOrEqual($fiche);
});

it('ne donne ni le nom ni le fichier des pièces de mandat à qui n\'a pas le droit mandate_documents', function (MemberRole $role, bool $visibles): void {
    confier($this);
    $signe = M::pieceSignee($this->org, $this->mandat);
    L::dans($this->org, fn () => Mandate::query()->whereKey($this->mandat->id)->update(['signed_file_id' => $signe]));
    $depose = M::pieceSignee($this->org, $this->mandat, DocumentsContext::PDF.'diagnostic');
    $this->postJson("/api/v1/org/{$this->org->id}/mandates/{$this->mandat->id}/documents", ['stored_file_id' => $depose, 'kind' => 'diagnostic'])->assertCreated();
    M::basculer($this, M::membre($this->org, $role));

    foreach (["/mandates/{$this->mandat->id}", "/mandants/{$this->mandant->id}"] as $chemin) {
        $reponse = $this->getJson(A::url($this->org, $chemin))->assertOk()->assertJsonPath('data.counts.documents', $visibles ? 2 : 0);
        $fichiers = array_column($reponse->json('data.documents'), 'file_id');
        sort($fichiers);
        $attendus = $visibles ? [$signe, $depose] : [];
        sort($attendus);

        expect($fichiers)->toBe($attendus);
        $visibles || expect($reponse->getContent())->not->toContain($signe)->not->toContain($depose)->not->toContain('avenant-signe');
    }
})->with([
    'titulaire' => [MemberRole::Owner, true],
    'administrateur' => [MemberRole::Admin, true],
    'gestionnaire' => [MemberRole::Manager, true],
    'comptable' => [MemberRole::Accountant, false],
]);
