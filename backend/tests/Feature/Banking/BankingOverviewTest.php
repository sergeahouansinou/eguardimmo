<?php

declare(strict_types=1);

use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Banking\BankingContext as B;
use Tests\Feature\Rent\RentContext as C;

beforeEach(function (): void {
    ['org' => $this->org, 'bail' => $this->bail, 'compte' => $this->compte] = B::loyers($this);
});

function bkEncaisserEtImporter(object $test): void
{
    C::payer($test, $test->org, $test->bail, 70000)->assertCreated();
    B::importer($test, $test->org, $test->compte, B::csv([['16/11/2026', 'VIR LOYER ROUX', '700,00'], ['17/11/2026', 'FRAIS BANCAIRES', '-12,00']]))->assertCreated();
}

it('donne les soldes, l\'écart et les compteurs du compte suivi', function (): void {
    bkEncaisserEtImporter($this);

    $r = $this->getJson(B::url($this->org, '/overview'))->assertOk();

    expect($r->json('data.account.id'))->toBe($this->compte)
        ->and($r->json('data.account'))->not->toHaveKey('identifier')
        ->and($r->json('data.bank_balance'))->toBe(['amount' => 68800, 'currency' => 'EUR'])
        ->and($r->json('data.bank_balance_source'))->toBeIn(['computed', 'statement', 'chained'])
        ->and($r->json('data.book_balance.amount'))->toBe(70000)
        ->and($r->json('data.gap.amount'))->toBe(1200)
        ->and($r->json('data.balance_as_of'))->toBe('2026-11-17')
        ->and($r->json('data.counts.unmatched'))->toBe(2)
        ->and($r->json('data.counts.suggested'))->toBeLessThanOrEqual(2)
        ->and($r->json('data.counts.matched'))->toBe(0)
        ->and($r->json('data.counts.reconciliations'))->toBe(0)
        ->and($r->json('data.last_statement.source'))->toBe('csv')
        ->and($r->json('data.last_reconciled_on'))->toBeNull()
        ->and($r->headers->get('Cache-Control'))->toContain('no-store');
});

it('répond sans solde bancaire tant qu\'aucun relevé n\'est importé', function (): void {
    $this->getJson(B::url($this->org, '/overview'))->assertOk()
        ->assertJsonPath('data.account.id', $this->compte)
        ->assertJsonPath('data.bank_balance', null)
        ->assertJsonPath('data.gap', null)
        ->assertJsonPath('data.last_statement', null);
});

it('compte les lignes à pointer pour le menu, propositions comprises', function (): void {
    bkEncaisserEtImporter($this);

    $compteurs = $this->getJson(B::url($this->org, '/counts'))->assertOk();
    $proposees = $this->getJson(B::url($this->org, '/lines?suggested=1'))->assertOk();

    expect($compteurs->json('data.unmatched'))->toBe(2)
        ->and($compteurs->json('data.suggested'))->toBe(count($proposees->json('data')))
        ->and($proposees->json('meta.total'))->toBe($compteurs->json('data.suggested'));
});

it('n\'ouvre jamais le compte d\'une autre organisation', function (): void {
    $this->getJson(B::url($this->org, '/overview?account_id='.Str::uuid7()))->assertNotFound()->assertJsonPath('code', 'bank_account_not_found');

    $autre = B::agence($this);
    app()->forgetInstance(CurrentOrganization::class);
    $this->getJson(B::url($autre, "/overview?account_id={$this->compte}"))->assertNotFound()->assertJsonPath('code', 'bank_account_not_found');
    $this->getJson(B::url($autre, '/counts'))->assertOk()->assertJsonPath('data.unmatched', 0);
});

it('cherche les lignes par libellé, montant et bornes, avec le total', function (): void {
    bkEncaisserEtImporter($this);
    $libelles = fn (string $filtre): array => array_column($this->getJson(B::url($this->org, "/lines?{$filtre}"))->assertOk()->json('data'), 'label');

    expect($libelles('q=roux'))->toBe(['VIR LOYER ROUX'])
        ->and($libelles('q=12,00'))->toBe(['FRAIS BANCAIRES'])
        ->and($libelles('q=%25'))->toBe([])
        ->and($libelles('amount_min=2000'))->toBe(['VIR LOYER ROUX'])
        ->and($libelles('amount_max=2000'))->toBe(['FRAIS BANCAIRES']);

    $page = $this->getJson(B::url($this->org, '/lines?per_page=1'))->assertOk();
    expect($page->json('data'))->toHaveCount(1)->and($page->json('meta.total'))->toBe(2)->and($page->json('meta.next_cursor'))->not->toBeNull()
        ->and($page->json('data.0'))->not->toHaveKey('book_lines');
});

it('joint les écritures proposées puis pointées', function (): void {
    bkEncaisserEtImporter($this);
    $ecritures = B::ecritures($this, $this->org, $this->compte);
    $lire = fn (): array => collect($this->getJson(B::url($this->org, '/lines?include=book'))->assertOk()->json('data'))->keyBy('label')->all();

    $avant = $lire();
    expect($avant['FRAIS BANCAIRES']['book_lines'])->toBe([]);

    foreach ($avant['VIR LOYER ROUX']['book_lines'] as $ecriture) {
        expect($ecriture['relation'])->toBe('suggestion')->and($ecriture['line_id'])->toBeIn($ecritures);
    }

    $ligne = $avant['VIR LOYER ROUX'];
    B::envoyer($this, 'POST', B::url($this->org, "/lines/{$ligne['id']}/match"), ['line_ids' => [], 'journal_line_ids' => $ecritures, 'lock_version' => $ligne['lock_version']])->assertCreated();

    $apres = $lire()['VIR LOYER ROUX']['book_lines'];
    expect($apres)->toHaveCount(1)
        ->and($apres[0]['relation'])->toBe('match')
        ->and($apres[0]['line_id'])->toBe($ecritures[0])
        ->and($apres[0]['amount']['amount'])->toBe(70000);
});

it('garde un nombre de requêtes constant avec les écritures jointes et l\'aperçu', function (): void {
    bkEncaisserEtImporter($this);
    $mesure = function (string $chemin): int {
        app()->forgetInstance(CurrentOrganization::class);
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(B::url($this->org, $chemin))->assertOk();
        DB::disableQueryLog();

        return count(DB::getQueryLog());
    };
    $chemins = ['/lines?include=book&per_page=100', '/overview', '/counts'];
    array_map($mesure, $chemins);
    $avant = array_map($mesure, $chemins);

    C::payer($this, $this->org, $this->bail, 10000)->assertCreated();
    C::payer($this, $this->org, $this->bail, 11000)->assertCreated();
    B::importer($this, $this->org, $this->compte, B::csv([['16/11/2026', 'VIR A', '100,00'], ['17/11/2026', 'VIR B', '110,00'], ['17/11/2026', 'VIR C', '5,00']], 'S'))->assertCreated();

    expect(array_map($mesure, $chemins))->toBe($avant);
});
