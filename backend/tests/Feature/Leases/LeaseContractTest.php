<?php

declare(strict_types=1);

use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\PaymentMethod;
use App\Modules\Leases\Enums\TermChangeReason;
use App\Modules\Leases\Models\Lease;
use App\Modules\Organizations\Enums\MemberRole;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Money\Money;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as R;

const PDF_FICHE = "%PDF-1.7\nfiche du bail\n%%EOF";

beforeEach(function (): void {
    L::semer();
    config(['leases.gotenberg.url' => 'http://gotenberg.test', 'leases.gotenberg.timeout' => 5]);
    Http::fake(['gotenberg.test/*' => Http::response(PDF_FICHE, 200)]);
    $this->org = L::organisation();
    $this->travelTo(CarbonImmutable::parse('2026-11-16 10:00:00'));
    $this->actingAs(L::titulaire($this->org));
});

/**
 * @return array{bail: Lease}
 */
function bailPourFiche(object $test): array
{
    $bail = R::bailSigne($test->org, [
        'reference' => 'BL-2026-0001', 'starts_on' => '2026-01-01', 'ends_on' => '2029-01-01', 'duration_months' => 36, 'tacit_renewal' => true,
        'due_day' => 5, 'payment_method' => PaymentMethod::Transfer, 'note' => 'Note interne confidentielle', 'signed_on' => '2025-12-15',
    ]);
    $locataire = L::partie($test->org);
    $garant = L::partie($test->org);

    R::occuper($test->org, $bail, L::lot($test->org));
    R::lier($test->org, $bail, $locataire);
    R::lier($test->org, $bail, $garant, [
        'role' => LeasePartyRole::Guarantor, 'guarantees_party_id' => $locataire->id,
        'guarantee_limit_amount' => Money::EUR(987654), 'guarantee_ends_on' => '2029-01-01',
    ]);
    $ancien = R::terme($test->org, $bail, 'rent', [...R::loyer(60000), 'valid_to' => '2026-07-01']);
    R::terme($test->org, $bail, 'rent', [...R::loyer(65050), 'valid_from' => '2026-07-01', 'reason' => TermChangeReason::Revision, 'replaces_id' => $ancien->id]);
    R::terme($test->org, $bail, 'charges_provision', [...R::loyer(8000), 'indexed' => false]);

    return ['bail' => $bail];
}

function htmlEnvoyeAGotenberg(): string
{
    $requetes = Http::recorded();

    $corps = $requetes->isEmpty() ? '' : $requetes->first()[0]->body();

    return preg_match('#<!doctype html>.*</html>#s', $corps, $html) === 1 ? $html[0] : $corps;
}

it('exige un jeton, le rôle owner, admin ou manager et l\'organisation du bail', function (): void {
    ['bail' => $bail] = bailPourFiche($this);
    $url = R::url($this->org, "/{$bail->id}/contract");

    auth()->forgetGuards();
    $this->getJson($url)->assertUnauthorized();

    R::changerDeCompte($this, L::membre($this->org, MemberRole::Accountant));
    $this->getJson($url)->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    R::changerDeCompte($this, L::titulaire(L::organisation()));
    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    R::changerDeCompte($this, L::membre($this->org, MemberRole::Manager));
    $this->get($url)->assertOk();
    Http::assertSentCount(1);
});

it('ne produit pas la fiche du bail d\'une autre organisation', function (): void {
    $autre = L::organisation();
    $etranger = R::bailSigne($autre);

    $this->getJson(R::url($this->org, "/{$etranger->id}/contract"))->assertNotFound()->assertJsonPath('code', 'lease_not_found');
    $this->getJson(R::url($this->org, '/pas-un-uuid/contract'))->assertNotFound();
    $this->getJson(R::url($this->org, '/'.fake()->uuid().'/contract'))->assertNotFound()->assertJsonPath('code', 'lease_not_found');
    Http::assertNothingSent();
});

it('renvoie un PDF en ligne, jamais mis en cache', function (): void {
    ['bail' => $bail] = bailPourFiche($this);

    $reponse = $this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk();

    expect($reponse->headers->get('Content-Type'))->toBe('application/pdf')
        ->and($reponse->headers->get('Content-Disposition'))->toBe('inline; filename="bail-BL-2026-0001.pdf"')
        ->and($reponse->headers->get('Cache-Control'))->toContain('no-store')->toContain('private')
        ->and($reponse->headers->get('X-Content-Type-Options'))->toBe('nosniff')
        ->and($reponse->getContent())->toStartWith('%PDF')->toBe(PDF_FICHE);
    Http::assertSent(fn (Request $r): bool => str_contains($r->url(), '/forms/chromium/convert/html'));
});

it('met dans la fiche le cadre, les lots, les parties et les montants en vigueur, sans la note ni les garanties chiffrées', function (): void {
    ['bail' => $bail] = bailPourFiche($this);

    $this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk();
    $html = htmlEnvoyeAGotenberg();

    foreach (['Fiche du bail BL-2026-0001', 'Agence du Port', 'Signé', '01/01/2026', '31/12/2028', '36 mois', 'Reconduction tacite', 'Oui', 'Le 5 de chaque période', 'Virement', 'Locataires', 'Garants', 'Loyer, charges et dépôt en vigueur', 'Bail signé le 15/12/2025'] as $attendu) {
        expect($html)->toContain($attendu);
    }
    expect($html)->toContain("650,50\u{00A0}€")->toContain("80,00\u{00A0}€")
        ->not->toContain("600,00\u{00A0}€")
        ->not->toContain('Note interne confidentielle')
        ->not->toContain('9876')
        ->not->toMatch('/\S+@\S+\.\S+/');
});

it('présente un montant en FCFA sans décimale', function (): void {
    $bail = R::bailSigne($this->org, ['reference' => 'BL-XOF', 'currency' => 'XOF', 'starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
    R::occuper($this->org, $bail, L::lot($this->org));
    R::lier($this->org, $bail, L::partie($this->org));
    R::terme($this->org, $bail, 'rent', ['amount' => Money::XOF(450000)]);

    $this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk();

    expect(htmlEnvoyeAGotenberg())->toContain("450\u{202F}000\u{00A0}XOF");
});

it('signale un bail brouillon sans mention de signature', function (): void {
    $bail = L::bail($this->org);

    $this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk();

    expect(htmlEnvoyeAGotenberg())->toContain('Brouillon')->not->toContain('Bail signé le');
});

it('assainit la référence dans le nom de fichier', function (): void {
    $bail = R::bailSigne($this->org, ['reference' => 'BL 2026/0001"x']);

    expect($this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk()->headers->get('Content-Disposition'))->toBe('inline; filename="bail-BL-2026-0001-x.pdf"');
});

it('journalise la production de la fiche', function (): void {
    ['bail' => $bail] = bailPourFiche($this);

    $this->get(R::url($this->org, "/{$bail->id}/contract"))->assertOk();

    expect(AuditLog::query()->where('action', 'leases.lease.contract_downloaded')->where('subject_id', $bail->id)->where('actor_user_id', L::titulaire($this->org)->id)->count())->toBe(1);
});

it('répond 503 sans rien produire quand le moteur PDF est indisponible', function (): void {
    ['bail' => $bail] = bailPourFiche($this);
    config(['leases.gotenberg.url' => 'http://panne.test']);
    Http::fake(['panne.test/*' => Http::response('erreur', 500)]);

    $this->getJson(R::url($this->org, "/{$bail->id}/contract"))->assertStatus(503)->assertJsonPath('code', 'lease_contract_unavailable');
    expect(AuditLog::query()->where('action', 'leases.lease.contract_downloaded')->count())->toBe(0);
});

it('limite la production à 30 fiches par minute', function (): void {
    ['bail' => $bail] = bailPourFiche($this);
    $url = R::url($this->org, "/{$bail->id}/contract");

    foreach (range(1, 30) as $n) {
        $this->get($url)->assertOk();
    }

    $this->getJson($url)->assertStatus(429);
});
