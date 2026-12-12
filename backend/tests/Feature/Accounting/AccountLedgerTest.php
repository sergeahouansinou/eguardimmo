<?php

declare(strict_types=1);

require_once __DIR__.'/helpers.php';

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Models\Account;
use App\Modules\Accounting\Models\JournalLine;
use App\Modules\Accounting\Models\LedgerMatch;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Str;
use Money\Money;

beforeEach(function (): void {
    $this->org = comptaOrganisation();
    $this->base = "/api/v1/org/{$this->org->id}/accounting";
    $this->roux = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Anaïs Roux']));
    $this->petit = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Louis Petit']));
    $roux = ['party' => $this->roux->id, 'lease' => (string) Str::uuid7()];
    $petit = ['party' => $this->petit->id, 'lease' => (string) Str::uuid7()];

    comptaPoster($this->org, comptaLoyer('gl:petit-sep', Money::EUR(51000), '2026-09-19', $petit));
    comptaPoster($this->org, comptaLoyer('gl:roux-oct', Money::EUR(45000), '2026-10-01', $roux));
    comptaPoster($this->org, comptaPaiement('gl:roux-pay', Money::EUR(45000), '2026-10-02', $roux));
    comptaPoster($this->org, comptaLoyer('gl:roux-nov', Money::EUR(45000), '2026-11-01', $roux));
    comptaPoster($this->org, comptaLoyer('gl:petit-oct', Money::EUR(51000), '2026-10-19', $petit));
    comptaPoster($this->org, comptaLoyer('gl:xof', Money::XOF(150000), '2026-10-05', $roux));

    $this->compte = comptaDans($this->org, fn (): string => Account::query()->where('role', AccountRole::TenantReceivable)->firstOrFail()->id);
    $this->requete = "/ledger?account={$this->compte}&currency=EUR&from=2026-10-01&to=2026-11-30";
});

it('exige une session : 401', function (): void {
    $this->getJson($this->base.$this->requete)->assertUnauthorized();
    $this->postJson("{$this->base}/ledger/matches", ['line_ids' => []])->assertUnauthorized();
    $this->deleteJson("{$this->base}/ledger/matches/".Str::uuid7())->assertUnauthorized();
});

it('refuse un non-membre et le gestionnaire, accepte le comptable', function (): void {
    $this->actingAs(comptaTitulaire(comptaOrganisation()))->getJson($this->base.$this->requete)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->actingAs(comptaMembre($this->org, MemberRole::Manager))->getJson($this->base.$this->requete)->assertForbidden();
    $this->actingAs(comptaMembre($this->org, MemberRole::Accountant))->getJson($this->base.$this->requete)->assertOk();
});

it('liste les lignes par partie avec le solde au fil des écritures et l\'ouverture', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson($this->base.$this->requete)->assertOk();

    expect($reponse->headers->get('Cache-Control'))->toContain('no-store')
        ->and($reponse->json('data.account.normal_side'))->toBe('debit')
        ->and($reponse->json('data.opening_balance'))->toBe(['amount' => 51000, 'currency' => 'EUR'])
        ->and(array_map(fn (array $g): string => $g['party']['name'], $reponse->json('data.groups')))->toBe(['Anaïs Roux', 'Louis Petit']);

    $roux = $reponse->json('data.groups.0');
    expect($roux['opening_balance']['amount'])->toBe(0)
        ->and(array_column($roux['lines'], 'date'))->toBe(['2026-10-01', '2026-10-02', '2026-11-01'])
        ->and(array_map(fn (array $l): int => $l['debit']['amount'], $roux['lines']))->toBe([45000, 0, 45000])
        ->and(array_map(fn (array $l): int => $l['credit']['amount'], $roux['lines']))->toBe([0, 45000, 0])
        ->and(array_map(fn (array $l): int => $l['balance']['amount'], $roux['lines']))->toBe([45000, 0, 45000])
        ->and($roux['closing_balance']['amount'])->toBe(45000);

    $petit = $reponse->json('data.groups.1');
    expect($petit['opening_balance']['amount'])->toBe(51000)
        ->and(array_map(fn (array $l): int => $l['balance']['amount'], $petit['lines']))->toBe([102000])
        ->and($petit['closing_balance']['amount'])->toBe(102000)
        ->and($reponse->json('data.debit.amount'))->toBe(141000)
        ->and($reponse->json('data.credit.amount'))->toBe(45000)
        ->and($reponse->json('data.closing_balance.amount'))->toBe(147000);
});

it('ne mélange pas les devises et borne la période', function (): void {
    $xof = $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/ledger?account={$this->compte}&currency=XOF&from=2026-10-01&to=2026-11-30")->assertOk();
    expect($xof->json('data.groups.0.lines.0.debit'))->toBe(['amount' => 150000, 'currency' => 'XOF'])->and($xof->json('data.groups'))->toHaveCount(1);

    $etroit = $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/ledger?account={$this->compte}&currency=EUR&from=2026-10-01&to=2026-10-01")->assertOk();
    expect(array_sum(array_map(fn (array $g): int => count($g['lines']), $etroit->json('data.groups'))))->toBe(1);
});

it('filtre sur une partie', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson($this->base.$this->requete."&party={$this->petit->id}")->assertOk();

    expect($reponse->json('data.groups'))->toHaveCount(1)->and($reponse->json('data.groups.0.party.name'))->toBe('Louis Petit');
});

it('rejette un compte inconnu ou d\'une autre organisation et des paramètres invalides', function (): void {
    $autre = comptaOrganisation();
    comptaPoster($autre, comptaLoyer('gl:autre', Money::EUR(100), '2026-10-01'));
    $compteAutre = comptaDans($autre, fn (): string => Account::query()->where('role', AccountRole::TenantReceivable)->firstOrFail()->id);
    $titulaire = comptaTitulaire($this->org);

    $this->actingAs($titulaire)->getJson("{$this->base}/ledger?account={$compteAutre}&currency=EUR&from=2026-10-01&to=2026-11-30")->assertNotFound()->assertJsonPath('code', 'account_not_found');
    $this->actingAs($titulaire)->getJson("{$this->base}/ledger?account={$this->compte}&currency=EUR&from=2026-11-30&to=2026-10-01")->assertUnprocessable();
    $this->actingAs($titulaire)->getJson("{$this->base}/ledger?currency=EUR&from=2026-10-01&to=2026-11-30")->assertUnprocessable();
});

function ligneDuGrandLivre(mixed $test, string $partie, string $date, string $sens): string
{
    $reponse = $test->actingAs(comptaTitulaire($test->org))->getJson($test->base.$test->requete)->assertOk();
    $groupe = array_values(array_filter($reponse->json('data.groups'), fn (array $g): bool => $g['party']['id'] === $partie))[0];

    return array_values(array_filter($groupe['lines'], fn (array $l): bool => $l['date'] === $date && $l[$sens]['amount'] > 0))[0]['id'];
}

it('lettre un débit et son crédit égaux et l\'affiche dans le grand livre', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $debit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $credit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');

    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])
        ->assertCreated()->assertJsonPath('data.code', 'A')->assertJsonPath('data.party_id', $this->roux->id);

    $lignes = $this->actingAs($titulaire)->getJson($this->base.$this->requete)->json('data.groups.0.lines');
    expect(array_map(fn (array $l): ?string => $l['match']['code'] ?? null, $lignes))->toBe(['A', 'A', null]);
});

it('journalise le lettrage et le délettrage avec les lignes concernées', function (): void {
    $debit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $credit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');
    $titulaire = comptaTitulaire($this->org);

    $lettrage = $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertCreated()->json('data.id');
    $this->actingAs($titulaire)->deleteJson("{$this->base}/ledger/matches/{$lettrage}")->assertNoContent();

    foreach (['accounting.ledger.matched', 'accounting.ledger.unmatched'] as $action) {
        $journal = DB::table('audit_logs')->where('action', $action)->get();
        expect($journal)->toHaveCount(1)
            ->and($journal[0]->subject_id)->toBe($lettrage)
            ->and($journal[0]->actor_user_id)->toBe($titulaire->id)
            ->and(collect(json_decode((string) $journal[0]->metadata, true)['line_ids'])->sort()->values()->all())->toBe(collect([$debit, $credit])->sort()->values()->all());
    }
});

it('refuse un lettrage déséquilibré, mixte ou incomplet', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $debitRoux = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $creditRoux = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');
    $debitNov = ligneDuGrandLivre($this, $this->roux->id, '2026-11-01', 'debit');
    $debitPetit = ligneDuGrandLivre($this, $this->petit->id, '2026-10-19', 'debit');

    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debitRoux, $debitNov]])->assertUnprocessable()->assertJsonPath('code', 'ledger_match_unbalanced');
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$creditRoux, $debitPetit]])->assertUnprocessable()->assertJsonPath('code', 'ledger_match_invalid');
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debitRoux]])->assertUnprocessable();
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debitRoux, $debitRoux]])->assertUnprocessable();
});

it('refuse une ligne déjà lettrée ou inconnue, sans effet sur les écritures', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $debit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $credit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');
    $avant = comptaDans($this->org, fn (): int => JournalLine::query()->count());

    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertCreated();
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertConflict()->assertJsonPath('code', 'ledger_match_line_taken');
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, (string) Str::uuid7()]])->assertNotFound()->assertJsonPath('code', 'ledger_match_line_not_found');

    expect(comptaDans($this->org, fn (): int => JournalLine::query()->count()))->toBe($avant);
});

it('cloisonne le lettrage par organisation', function (): void {
    $debit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $credit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');
    $autre = comptaOrganisation();

    app()->forgetInstance(CurrentOrganization::class);
    $this->actingAs(comptaTitulaire($autre))->postJson("/api/v1/org/{$autre->id}/accounting/ledger/matches", ['line_ids' => [$debit, $credit]])->assertNotFound()->assertJsonPath('code', 'ledger_match_line_not_found');

    app()->forgetInstance(CurrentOrganization::class);
    $lettrage = $this->actingAs(comptaTitulaire($this->org))->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertCreated()->json('data.id');
    app()->forgetInstance(CurrentOrganization::class);
    $this->actingAs(comptaTitulaire($autre))->deleteJson("/api/v1/org/{$autre->id}/accounting/ledger/matches/{$lettrage}")->assertNotFound()->assertJsonPath('code', 'ledger_match_not_found');
});

it('réserve l\'écriture du lettrage aux rôles comptables et délettre', function (): void {
    $debit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit');
    $credit = ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit');

    $this->actingAs(comptaMembre($this->org, MemberRole::Manager))->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertForbidden();

    $comptable = comptaMembre($this->org, MemberRole::Accountant);
    $lettrage = $this->actingAs($comptable)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertCreated()->json('data.id');

    $this->actingAs(comptaMembre($this->org, MemberRole::Manager))->deleteJson("{$this->base}/ledger/matches/{$lettrage}")->assertForbidden();
    $this->actingAs($comptable)->deleteJson("{$this->base}/ledger/matches/{$lettrage}")->assertNoContent();

    $lignes = $this->actingAs($comptable)->getJson($this->base.$this->requete)->json('data.groups.0.lines');
    expect(array_map(fn (array $l): mixed => $l['match'], $lignes))->toBe([null, null, null]);

    $this->actingAs($comptable)->deleteJson("{$this->base}/ledger/matches/{$lettrage}")->assertNotFound();
    $this->actingAs($comptable)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$debit, $credit]])->assertCreated()->assertJsonPath('data.code', 'A');
});

it('numérote les lettrages A, B, puis AA au-delà de 26', function (): void {
    expect(LedgerMatch::codeOf(1))->toBe('A')
        ->and(LedgerMatch::codeOf(26))->toBe('Z')
        ->and(LedgerMatch::codeOf(27))->toBe('AA')
        ->and(LedgerMatch::codeOf(52))->toBe('AZ')
        ->and(LedgerMatch::codeOf(53))->toBe('BA');
});

it('oriente le solde selon le côté normal du compte', function (): void {
    $produits = comptaDans($this->org, fn (): string => Account::query()->where('role', AccountRole::RentRevenue)->firstOrFail()->id);

    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson("{$this->base}/ledger?account={$produits}&currency=EUR&from=2026-10-01&to=2026-11-30")->assertOk();

    expect($reponse->json('data.account.normal_side'))->toBe('credit')
        ->and($reponse->json('data.opening_balance.amount'))->toBe(51000)
        ->and($reponse->json('data.closing_balance.amount'))->toBe(192000)
        ->and(array_map(fn (array $l): int => $l['balance']['amount'], $reponse->json('data.groups.0.lines')))->toBe([45000, 90000]);
});

it('attribue des codes successifs aux lettrages d\'un même compte', function (): void {
    $titulaire = comptaTitulaire($this->org);
    comptaPoster($this->org, comptaPaiement('gl:petit-pay', Money::EUR(51000), '2026-10-20', ['party' => $this->petit->id, 'lease' => (string) Str::uuid7()]));

    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [
        ligneDuGrandLivre($this, $this->roux->id, '2026-10-01', 'debit'),
        ligneDuGrandLivre($this, $this->roux->id, '2026-10-02', 'credit'),
    ]])->assertCreated()->assertJsonPath('data.code', 'A');

    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [
        ligneDuGrandLivre($this, $this->petit->id, '2026-10-19', 'debit'),
        ligneDuGrandLivre($this, $this->petit->id, '2026-10-20', 'credit'),
    ]])->assertCreated()->assertJsonPath('data.code', 'B');
});
