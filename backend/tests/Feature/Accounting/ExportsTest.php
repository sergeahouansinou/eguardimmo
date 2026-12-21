<?php

declare(strict_types=1);

require_once __DIR__.'/helpers.php';

use App\Modules\Accounting\Data\EntryData;
use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Models\Account;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use App\Shared\Audit\AuditLog;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Http\Client\Factory;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use Money\Money;
use Tests\Feature\Documents\DocumentsContext;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-13 10:00:00'));
    config(['accounting.gotenberg.url' => 'http://gotenberg.test']);
    Http::fake(['gotenberg.test/*' => Http::response(DocumentsContext::PDF, 200)]);

    $this->org = comptaOrganisation();
    $this->base = "/api/v1/org/{$this->org->id}/accounting";
    $this->roux = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Anaïs Roux']));
    $this->petit = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Louis Petit']));
    $this->kofi = comptaDans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Kofi Mensah']));
    $this->bailRoux = (string) Str::uuid7();
    $this->bailPetit = (string) Str::uuid7();
    $roux = ['party' => $this->roux->id, 'lease' => $this->bailRoux];
    $petit = ['party' => $this->petit->id, 'lease' => $this->bailPetit];

    comptaPoster($this->org, comptaLoyer('ex:petit-sep', Money::EUR(51000), '2026-09-19', $petit));
    comptaPoster($this->org, comptaLoyer('ex:roux-oct', Money::EUR(45000), '2026-10-01', $roux));
    comptaPoster($this->org, comptaPaiement('ex:roux-pay', Money::EUR(45000), '2026-10-02', $roux));
    comptaPoster($this->org, comptaLoyer('ex:roux-nov', Money::EUR(45000), '2026-11-01', $roux));
    comptaPoster($this->org, comptaLoyer('ex:petit-oct', Money::EUR(51000), '2026-10-19', $petit));
    comptaPoster($this->org, comptaLoyer('ex:kofi-xof', Money::XOF(150000), '2026-10-05', ['party' => $this->kofi->id, 'lease' => (string) Str::uuid7()]));

    $this->compte = comptaDans($this->org, fn (): string => Account::query()->where('role', AccountRole::TenantReceivable)->firstOrFail()->id);
});

function exUrl(object $test, string $type, array $params = []): string
{
    $defauts = ['currency' => 'EUR', 'from' => '2026-10-01', 'to' => '2026-11-30', 'format' => 'csv'];

    if ($type === 'ledger') {
        $defauts['account'] = $test->compte;
    }

    $requete = http_build_query(array_filter([...$defauts, ...$params], fn (mixed $valeur): bool => $valeur !== null));
    $chemin = match ($type) {
        'ledger' => '/ledger/export',
        'balance' => '/accounts/export',
        'bail' => "/leases/{$test->bailRoux}/statement/export",
    };

    return $test->base.$chemin.($type === 'bail' ? '' : '').'?'.$requete;
}

/**
 * @param  array<string, string|null>  $refs
 */
function exAvecLibelle(string $cle, string $libelle, array $refs): EntryData
{
    $base = comptaLoyer($cle, Money::EUR(1000), '2026-10-20', $refs);

    return new EntryData($base->journal, $base->date, $libelle, $base->sourceType, $base->sourceId, $base->idempotencyKey, $base->lines);
}

/**
 * @return list<list<string>>
 */
function exLignes(string $contenu): array
{
    expect(str_starts_with($contenu, "\u{FEFF}"))->toBeTrue()->and(str_ends_with($contenu, "\r\n"))->toBeTrue();

    return array_map(fn (string $ligne): array => str_getcsv($ligne, ';', '"', ''), explode("\r\n", substr($contenu, 3, -2)));
}

function exTelecharger(object $test, string $type, array $params = [], string $format = 'csv'): string
{
    $reponse = $test->actingAs(comptaTitulaire($test->org))->get(exUrl($test, $type, ['format' => $format, ...$params]))->assertOk();

    return $reponse->getContent();
}

function exSurPdf(string $type): string
{
    return match ($type) {
        'ledger' => 'grand-livre',
        'balance' => 'balance',
        'bail' => 'situation-bail',
    };
}

it('exige une session : 401', function (string $type): void {
    $this->get(exUrl($this, $type))->assertUnauthorized();
})->with(['ledger', 'balance', 'bail']);

it('refuse le gestionnaire (403) et l\'organisation d\'une autre agence (404)', function (string $type): void {
    $etranger = comptaTitulaire(comptaOrganisation());

    $this->actingAs(comptaMembre($this->org, MemberRole::Manager))->getJson(exUrl($this, $type))->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->actingAs($etranger)->getJson(exUrl($this, $type))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
})->with(['ledger', 'balance', 'bail']);

it('ouvre l\'export au titulaire, à l\'administrateur et au comptable', function (MemberRole $role): void {
    $compte = $role === MemberRole::Owner ? comptaTitulaire($this->org) : comptaMembre($this->org, $role);

    foreach (['ledger', 'balance', 'bail'] as $type) {
        $this->actingAs($compte)->get(exUrl($this, $type))->assertOk();
    }
})->with([MemberRole::Owner, MemberRole::Admin, MemberRole::Accountant]);

it('ne lit jamais le grand livre d\'une autre organisation', function (): void {
    $autre = comptaOrganisation();
    $titulaire = comptaTitulaire($autre);
    app()->forgetInstance(CurrentOrganization::class);
    $base = "/api/v1/org/{$autre->id}/accounting";

    $this->actingAs($titulaire)->getJson("{$base}/ledger/export?account={$this->compte}&currency=EUR&from=2026-10-01&to=2026-11-30&format=csv")
        ->assertNotFound()->assertJsonPath('code', 'account_not_found');

    $situation = $this->actingAs($titulaire)->get("{$base}/leases/{$this->bailRoux}/statement/export?currency=EUR&from=2026-10-01&to=2026-11-30&format=csv")->assertOk();
    expect(exLignes($situation->getContent()))->toBe([
        ['Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde'],
        ['', '', '', 'Solde d\'ouverture', '', '', '0,00'],
        ['', '', '', 'Solde de clôture', '', '', '0,00'],
    ]);

    $balance = $this->actingAs($titulaire)->get("{$base}/accounts/export?currency=EUR&from=2026-10-01&to=2026-11-30&format=csv")->assertOk();
    expect(exLignes($balance->getContent()))->toBe([
        ['Compte', 'Libellé', 'Sens', 'Solde initial', 'Débit', 'Crédit', 'Solde final'],
        ['', 'Total', '', '', '0,00', '0,00', ''],
    ]);
});

it('refuse des paramètres manquants ou hors liste : 422', function (string $type): void {
    $titulaire = comptaTitulaire($this->org);
    $invalides = [
        ['format' => null],
        ['format' => 'xls'],
        ['currency' => null],
        ['currency' => 'ZZZ'],
        ['from' => null],
        ['to' => null],
        ['from' => '2026-11-30', 'to' => '2026-10-01'],
        ['from' => '01/10/2026'],
    ];

    foreach ($invalides as $params) {
        $this->actingAs($titulaire)->getJson(exUrl($this, $type, $params))->assertUnprocessable();
    }
})->with(['ledger', 'balance', 'bail']);

it('refuse un compte manquant ou mal formé et un tiers mal formé : 422', function (): void {
    $titulaire = comptaTitulaire($this->org);

    $this->actingAs($titulaire)->getJson(exUrl($this, 'ledger', ['account' => null]))->assertUnprocessable();
    $this->actingAs($titulaire)->getJson(exUrl($this, 'ledger', ['account' => 'pas-un-uuid']))->assertUnprocessable();
    $this->actingAs($titulaire)->getJson(exUrl($this, 'ledger', ['party' => 'pas-un-uuid']))->assertUnprocessable();
    $this->actingAs($titulaire)->getJson(exUrl($this, 'ledger', ['account' => (string) Str::uuid7()]))->assertNotFound()->assertJsonPath('code', 'account_not_found');
});

it('exporte le grand livre en CSV : tiers, ouvertures, lignes, totaux, en-têtes', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->get(exUrl($this, 'ledger'))->assertOk();

    expect($reponse->headers->get('Content-Type'))->toBe('text/csv; charset=UTF-8')
        ->and($reponse->headers->get('Content-Disposition'))->toBe('attachment; filename="grand-livre-2026-10-01-2026-11-30.csv"')
        ->and($reponse->headers->get('Cache-Control'))->toContain('no-store')->toContain('private')
        ->and($reponse->headers->get('X-Content-Type-Options'))->toBe('nosniff')
        ->and($reponse->getContent())->toContain('"Tiers";"Date";"Journal"')
        ->and(exLignes($reponse->getContent()))->toBe([
            ['Tiers', 'Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde', 'Lettrage'],
            ['', '', '', '', 'Solde d\'ouverture du compte', '', '', '510,00', ''],
            ['Anaïs Roux', '', '', '', 'Solde d\'ouverture', '', '', '0,00', ''],
            ['Anaïs Roux', '2026-10-01', 'Loyers', '2026-000002', 'Loyer novembre', '450,00', '', '450,00', ''],
            ['Anaïs Roux', '2026-10-02', 'Banque', '2026-000003', 'Encaissement', '', '450,00', '0,00', ''],
            ['Anaïs Roux', '2026-11-01', 'Loyers', '2026-000004', 'Loyer novembre', '450,00', '', '450,00', ''],
            ['Anaïs Roux', '', '', '', 'Total du tiers', '900,00', '450,00', '450,00', ''],
            ['Louis Petit', '', '', '', 'Solde d\'ouverture', '', '', '510,00', ''],
            ['Louis Petit', '2026-10-19', 'Loyers', '2026-000005', 'Loyer novembre', '510,00', '', '1020,00', ''],
            ['Louis Petit', '', '', '', 'Total du tiers', '510,00', '0,00', '1020,00', ''],
            ['', '', '', '', 'Total du compte', '1410,00', '450,00', '1470,00', ''],
        ])
        ->and($reponse->getContent())->not->toContain('Kofi Mensah');
});

it('reprend le code de lettrage dans le CSV du grand livre', function (): void {
    $titulaire = comptaTitulaire($this->org);
    $lignes = $this->actingAs($titulaire)->getJson("{$this->base}/ledger?account={$this->compte}&currency=EUR&from=2026-10-01&to=2026-11-30")->assertOk()->json('data.groups.0.lines');
    $this->actingAs($titulaire)->postJson("{$this->base}/ledger/matches", ['line_ids' => [$lignes[0]['id'], $lignes[1]['id']]])->assertCreated();

    $csv = exLignes($this->actingAs($titulaire)->get(exUrl($this, 'ledger', ['party' => $this->roux->id]))->assertOk()->getContent());

    expect(array_column($csv, 8))->toBe(['Lettrage', '', '', 'A', 'A', '', '', ''])
        ->and(array_column($csv, 0))->not->toContain('Louis Petit');
});

it('exporte la situation d\'un bail en CSV avec ouverture et clôture', function (): void {
    expect(exLignes(exTelecharger($this, 'bail')))->toBe([
        ['Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde'],
        ['', '', '', 'Solde d\'ouverture', '', '', '0,00'],
        ['2026-10-01', 'Loyers', '2026-000002', 'Loyer novembre', '450,00', '', '450,00'],
        ['2026-10-02', 'Banque', '2026-000003', 'Encaissement', '', '450,00', '0,00'],
        ['2026-11-01', 'Loyers', '2026-000004', 'Loyer novembre', '450,00', '', '450,00'],
        ['', '', '', 'Solde de clôture', '', '', '450,00'],
    ]);

    $reponse = $this->actingAs(comptaTitulaire($this->org))->get("{$this->base}/leases/{$this->bailPetit}/statement/export?currency=EUR&from=2026-10-01&to=2026-11-30&format=csv")->assertOk();

    expect($reponse->headers->get('Content-Disposition'))->toBe('attachment; filename="situation-bail-2026-10-01-2026-11-30.csv"')
        ->and(exLignes($reponse->getContent()))->toBe([
            ['Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde'],
            ['', '', '', 'Solde d\'ouverture', '', '', '510,00'],
            ['2026-10-19', 'Loyers', '2026-000005', 'Loyer novembre', '510,00', '', '1020,00'],
            ['', '', '', 'Solde de clôture', '', '', '1020,00'],
        ]);
});

it('exporte la balance en CSV, uniquement les comptes mouvementés dans la devise', function (): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->get(exUrl($this, 'balance'))->assertOk();

    expect($reponse->headers->get('Content-Disposition'))->toBe('attachment; filename="balance-2026-10-01-2026-11-30.csv"')
        ->and(exLignes($reponse->getContent()))->toBe([
            ['Compte', 'Libellé', 'Sens', 'Solde initial', 'Débit', 'Crédit', 'Solde final'],
            ['1000', 'Banque', 'Débit', '0,00', '450,00', '0,00', '450,00'],
            ['2000', 'Créances locataires', 'Débit', '510,00', '1410,00', '450,00', '1470,00'],
            ['4000', 'Produits de loyers', 'Crédit', '510,00', '0,00', '1410,00', '1920,00'],
            ['', 'Total', '', '', '1860,00', '1860,00', ''],
        ]);
});

it('borne la balance à la date de fin : les mouvements postérieurs sont ignorés', function (): void {
    expect(exLignes(exTelecharger($this, 'balance', ['to' => '2026-10-02'])))->toBe([
        ['Compte', 'Libellé', 'Sens', 'Solde initial', 'Débit', 'Crédit', 'Solde final'],
        ['1000', 'Banque', 'Débit', '0,00', '450,00', '0,00', '450,00'],
        ['2000', 'Créances locataires', 'Débit', '510,00', '450,00', '450,00', '510,00'],
        ['4000', 'Produits de loyers', 'Crédit', '510,00', '0,00', '450,00', '960,00'],
        ['', 'Total', '', '', '900,00', '900,00', ''],
    ]);
});

it('sans décimale en XOF : montants entiers et seul le tiers de cette devise', function (): void {
    expect(exLignes(exTelecharger($this, 'ledger', ['currency' => 'XOF', 'to' => '2026-10-31'])))->toBe([
        ['Tiers', 'Date', 'Journal', 'Pièce', 'Libellé', 'Débit', 'Crédit', 'Solde', 'Lettrage'],
        ['', '', '', '', 'Solde d\'ouverture du compte', '', '', '0', ''],
        ['Kofi Mensah', '', '', '', 'Solde d\'ouverture', '', '', '0', ''],
        ['Kofi Mensah', '2026-10-05', 'Loyers', '2026-000006', 'Loyer novembre', '150000', '', '150000', ''],
        ['Kofi Mensah', '', '', '', 'Total du tiers', '150000', '0', '150000', ''],
        ['', '', '', '', 'Total du compte', '150000', '0', '150000', ''],
    ]);

    expect(exLignes(exTelecharger($this, 'balance', ['currency' => 'XOF'])))->toBe([
        ['Compte', 'Libellé', 'Sens', 'Solde initial', 'Débit', 'Crédit', 'Solde final'],
        ['2000', 'Créances locataires', 'Débit', '0', '150000', '0', '150000'],
        ['4000', 'Produits de loyers', 'Crédit', '0', '0', '150000', '150000'],
        ['', 'Total', '', '', '150000', '150000', ''],
    ]);

    $csv = exTelecharger($this, 'ledger', ['currency' => 'XOF', 'to' => '2026-10-31']);
    expect($csv)->not->toContain('Anaïs Roux')->not->toContain('Louis Petit');
});

it('neutralise les formules des libellés dans le CSV', function (): void {
    comptaPoster($this->org, exAvecLibelle('ex:formule', '=1+1', ['party' => $this->petit->id, 'lease' => $this->bailPetit]));

    $csv = exTelecharger($this, 'ledger', ['party' => $this->petit->id]);

    expect($csv)->toContain(";\"'=1+1\";")->not->toContain(';"=1+1";');
});

it('exporte en PDF via Gotenberg avec le contenu du grand livre', function (string $type, array $attendus): void {
    $reponse = $this->actingAs(comptaTitulaire($this->org))->get(exUrl($this, $type, ['format' => 'pdf']))->assertOk();

    expect($reponse->headers->get('Content-Type'))->toBe('application/pdf')
        ->and($reponse->headers->get('Content-Disposition'))->toBe('attachment; filename="'.exSurPdf($type).'-2026-10-01-2026-11-30.pdf"')
        ->and($reponse->headers->get('Cache-Control'))->toContain('no-store')->toContain('private')
        ->and($reponse->headers->get('X-Content-Type-Options'))->toBe('nosniff')
        ->and(str_starts_with($reponse->getContent(), '%PDF'))->toBeTrue();

    Http::assertSentCount(1);
    Http::assertSent(function (Request $requete) use ($attendus): bool {
        foreach ($attendus as $texte) {
            if (! str_contains($requete->body(), $texte)) {
                return false;
            }
        }

        return str_contains($requete->url(), 'gotenberg.test/forms/chromium/convert/html');
    });
})->with([
    'grand livre' => ['ledger', ['Grand livre', 'Compte 2000', 'Créances locataires', 'Du 01/10/2026 au 30/11/2026', 'Anaïs Roux', 'Tiers : Louis Petit', "1\u{202F}470,00", '2026-000005']],
    'balance' => ['balance', ['Balance générale', 'Produits de loyers', "1\u{202F}920,00", 'Devise : EUR']],
    'situation de bail' => ['bail', ['Situation du bail', 'Loyer novembre', 'Encaissement', '450,00']],
]);

it('échappe le HTML des libellés dans le PDF', function (): void {
    comptaPoster($this->org, exAvecLibelle('ex:html', '<script>alert(1)</script>', ['party' => $this->roux->id, 'lease' => $this->bailRoux]));

    exTelecharger($this, 'bail', format: 'pdf');

    Http::assertSent(fn (Request $requete): bool => str_contains($requete->body(), '&lt;script&gt;') && ! str_contains($requete->body(), '<script>alert'));
});

it('refuse un PDF de plus de 731 jours mais accepte le CSV et 731 jours exactement', function (string $type): void {
    $titulaire = comptaTitulaire($this->org);

    $this->actingAs($titulaire)->getJson(exUrl($this, $type, ['format' => 'pdf', 'from' => '2024-01-01', 'to' => '2026-01-01']))
        ->assertUnprocessable()->assertJsonPath('code', 'accounting_export_period_too_long');
    Http::assertNothingSent();

    $this->actingAs($titulaire)->get(exUrl($this, $type, ['format' => 'csv', 'from' => '2024-01-01', 'to' => '2026-01-01']))->assertOk();
    $this->actingAs($titulaire)->get(exUrl($this, $type, ['format' => 'pdf', 'from' => '2024-01-01', 'to' => '2025-12-31']))->assertOk();
})->with(['ledger', 'balance', 'bail']);

it('refuse un export de plus de lignes que le plafond : 422', function (string $type): void {
    config(['accounting.export_max_rows' => 1]);

    foreach (['csv', 'pdf'] as $format) {
        $this->actingAs(comptaTitulaire($this->org))->getJson(exUrl($this, $type, ['format' => $format]))
            ->assertUnprocessable()->assertJsonPath('code', 'accounting_export_too_large')
            ->assertJsonPath('detail', 'Trop de lignes pour un export : réduisez la période.');
    }

    Http::assertNothingSent();
    expect(AuditLog::query()->where('action', 'accounting.export.generated')->count())->toBe(0);
})->with(['ledger', 'balance', 'bail']);

it('accepte un export au plafond exact', function (): void {
    config(['accounting.export_max_rows' => 4]);

    exTelecharger($this, 'ledger');
    exTelecharger($this, 'balance', ['to' => '2026-10-02']);
    $this->actingAs(comptaTitulaire($this->org))->getJson(exUrl($this, 'ledger', ['to' => '2026-11-30', 'party' => $this->petit->id]))->assertOk();
});

it('renvoie 503 avec Retry-After quand Gotenberg est en panne, sans écrire d\'audit', function (string $type): void {
    Http::swap(new Factory);
    Http::fake(['gotenberg.test/*' => Http::response('erreur', 500)]);

    $reponse = $this->actingAs(comptaTitulaire($this->org))->getJson(exUrl($this, $type, ['format' => 'pdf']))
        ->assertStatus(503)->assertJsonPath('code', 'accounting_pdf_unavailable');

    expect($reponse->headers->get('Retry-After'))->toBe('30')
        ->and(AuditLog::query()->where('action', 'accounting.export.generated')->count())->toBe(0);

    $this->actingAs(comptaTitulaire($this->org))->get(exUrl($this, $type, ['format' => 'csv']))->assertOk();
})->with(['ledger', 'balance', 'bail']);

it('renvoie 503 quand Gotenberg n\'est pas configuré', function (): void {
    config(['accounting.gotenberg.url' => '']);

    $this->actingAs(comptaTitulaire($this->org))->getJson(exUrl($this, 'ledger', ['format' => 'pdf']))->assertStatus(503)->assertJsonPath('code', 'accounting_pdf_unavailable');
});

it('journalise chaque export sans donnée personnelle', function (): void {
    exTelecharger($this, 'ledger');
    exTelecharger($this, 'balance', format: 'pdf');
    exTelecharger($this, 'bail');

    $journal = AuditLog::query()->where('action', 'accounting.export.generated')->orderBy('occurred_at')->get();

    expect($journal)->toHaveCount(3)
        ->and($journal->map(fn (AuditLog $ligne): array => $ligne->metadata)->all())->toBe([
            ['account_id' => $journal[0]->metadata['account_id'], 'party_id' => null, 'type' => 'ledger', 'format' => 'csv', 'rows' => 4, 'from' => '2026-10-01', 'to' => '2026-11-30'],
            ['type' => 'trial_balance', 'format' => 'pdf', 'rows' => 3, 'from' => '2026-10-01', 'to' => '2026-11-30'],
            ['lease_id' => $journal[2]->metadata['lease_id'], 'type' => 'lease_statement', 'format' => 'csv', 'rows' => 3, 'from' => '2026-10-01', 'to' => '2026-11-30'],
        ])
        ->and(Str::isUuid($journal[0]->metadata['account_id']) && Str::isUuid($journal[2]->metadata['lease_id']))->toBeTrue()
        ->and($journal->every(fn (AuditLog $ligne): bool => $ligne->organization_id === $this->org->id && $ligne->actor_user_id === comptaTitulaire($this->org)->id))->toBeTrue()
        ->and($journal->pluck('route')->all())->toBe(['accounting.ledger.export', 'accounting.accounts.export', 'accounting.leases.statement-export'])
        ->and((string) $journal->pluck('metadata')->toJson())->not->toContain('Anaïs')->not->toContain('Roux');
});

it('limite le débit des exports à 10 par minute', function (): void {
    $titulaire = comptaTitulaire($this->org);

    foreach (range(1, 10) as $i) {
        $this->actingAs($titulaire)->get(exUrl($this, 'balance'))->assertOk();
    }

    $this->actingAs($titulaire)->get(exUrl($this, 'balance'))->assertStatus(429);
});
