<?php

declare(strict_types=1);

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\PublicApi\Certificates;
use App\Modules\Inspections\Models\Inspection;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseNoticeRequest;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Parties\Models\Party;
use Carbon\CarbonImmutable;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Mandates\MandatesSecurityContext as X;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    config(['invoicing.gotenberg.url' => 'http://gotenberg.test']);
    $this->org = C::organisation();
    I::identite($this->org);

    ['bail' => $this->dette, 'lot' => $this->lotDette, 'locataire' => $this->debiteur] = C::bail($this->org);
    $this->mandant = L::dans($this->org, fn () => M::partie($this->org));
    $this->mandat = M::actif($this->org, $this->lotDette, $this->mandant, ['ends_on' => '2027-12-31']);
    C::emises($this->org, $this->dette, $this);

    ['bail' => $this->preavis, 'locataire' => $this->partant] = C::bail($this->org, charges: 0);
    L::dans($this->org, fn () => Lease::query()->whereKey($this->preavis->id)->update([
        'notice_received_on' => '2026-11-01', 'notice_given_by' => 'tenant', 'notice_departure_on' => '2027-02-01', 'termination_reason' => 'mutation',
    ]));
    L::dans($this->org, fn () => app(Certificates::class)->record(
        new DocumentSubject('lease', $this->preavis->id), CertificateTypeSemantic::HomeInsurance, CarbonImmutable::parse('2026-01-01'), CarbonImmutable::parse('2026-12-31'), null,
    ));

    ['bail' => $this->fini, 'locataire' => $this->ancien] = C::bail($this->org, ['starts_on' => '2025-01-01', 'ends_on' => '2026-06-01', 'signed_on' => '2024-12-15']);
    $this->saisi = L::partie($this->org);
});

function liste(object $test, string $chemin): array
{
    return $test->getJson(R::url($test->org, $chemin))->assertOk()->json();
}

function ids(array $reponse): array
{
    return array_column($reponse['data'], 'id');
}

function demander(object $test, Lease $bail, Party $partie, string $statut = 'submitted'): string
{
    return L::dans($test->org, fn (): string => LeaseNoticeRequest::query()->forceCreate([
        'lease_id' => $bail->id, 'party_id' => $partie->id, 'reason_key' => 'ordinary', 'requested_departure_on' => '2027-02-20',
        'earliest_departure_on' => '2027-02-16', 'consent_version' => 'v1', 'client_id' => (string) Str::uuid7(), 'status' => $statut,
    ])->id);
}

function etatDesLieuxDuBail(object $test, Lease $bail, string $genre, array $signataires = []): string
{
    return L::dans($test->org, fn (): string => Inspection::factory()->create([
        'lease_id' => $bail->id, 'kind' => $genre, 'signatories' => $signataires, 'created_by_user_id' => L::titulaire($test->org)->id,
    ])->id);
}

function chemins(object $test): array
{
    return ['/tenants', "/tenants/{$test->debiteur->id}", '/leases', "/leases/{$test->dette->id}", '/notices', '/inspections'];
}

it('exige un jeton, la bonne organisation et le rôle attendu', function (): void {
    $autre = C::organisation();
    auth()->forgetGuards();

    foreach (chemins($this) as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertUnauthorized();
    }

    foreach (MemberRole::cases() as $role) {
        P::changerDeCompte($this, L::membre($this->org, $role));

        foreach (chemins($this) as $chemin) {
            $equipe = in_array($chemin, ['/notices', '/inspections'], true);
            $this->getJson(R::url($this->org, $chemin))->assertStatus($equipe && $role === MemberRole::Accountant ? 403 : 200);
        }
    }

    P::changerDeCompte($this, L::titulaire($autre));

    foreach (chemins($this) as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    $this->getJson(R::url($autre, "/tenants/{$this->debiteur->id}"))->assertNotFound()->assertJsonPath('code', 'party_not_found');
    $this->getJson(R::url($autre, "/leases/{$this->dette->id}"))->assertNotFound()->assertJsonPath('code', 'lease_not_found');

    foreach (['/tenants', '/leases', '/notices', '/inspections'] as $chemin) {
        expect($this->getJson(R::url($autre, $chemin))->assertOk()->json('data'))->toBe([]);
    }
});

it('refuse un jeton opérateur, ne se met pas en cache et valide les paramètres en liste blanche', function (): void {
    $this->getJson(R::url($this->org, '/tenants'))->assertOk()->assertHeader('Cache-Control', 'no-store, private');

    foreach (['/tenants?view=autre', '/tenants?sort=iban', '/tenants?age=10', '/tenants?per_page=101', '/leases?state=x', '/leases?mandant=1', '/notices?departure_from=demain', '/inspections?kind=planned', '/inspections?published=oui', '/notices?lease=1', '/inspections?q='.str_repeat('a', 101)] as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertUnprocessable();
    }

    $membre = L::membre($this->org, MemberRole::Owner);
    X::changer();
    $this->withToken(X::jetonOperateur($membre))->getJson(R::url($this->org, '/tenants'))
        ->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});

it('sert aussi un bailleur particulier', function (): void {
    $perso = C::organisation(OrganizationKind::Individual, 'Mon patrimoine');
    X::changer();
    $this->actingAs(L::titulaire($perso));

    foreach (['/tenants', '/leases', '/notices', '/inspections'] as $chemin) {
        $this->getJson(R::url($perso, $chemin))->assertOk()->assertJsonPath('data', []);
    }
});

it('compose la liste des locataires, ses onglets, ses indicateurs et ses filtres', function (): void {
    $du = C::du($this->org, $this->dette);
    $reponse = liste($this, '/tenants');
    $lignes = collect($reponse['data'])->keyBy('id');

    expect($reponse['counts'])->toBe(['all' => 2, 'debt' => 1, 'notice' => 1, 'without_insurance' => 1, 'former' => 1, 'without_lease' => 1, 'to_follow' => 2])
        ->and($du)->toBeGreaterThan(0)
        ->and($lignes[$this->debiteur->id])->toMatchArray(['state' => 'unpaid', 'since' => '2026-01-01', 'leases_count' => 1])
        ->and($lignes[$this->debiteur->id]['debt']['amount'])->toBe(['amount' => $du, 'currency' => 'EUR'])
        ->and($lignes[$this->debiteur->id]['debt']['days_late'])->toBeGreaterThan(0)
        ->and($lignes[$this->debiteur->id]['rent']['total']['amount'])->toBe(70000)
        ->and($lignes[$this->debiteur->id]['mandant']['id'])->toBe($this->mandant->id)
        ->and($lignes[$this->debiteur->id]['insurance'])->toBe(['state' => 'missing', 'until' => null])
        ->and($lignes[$this->partant->id])->toMatchArray(['state' => 'notice', 'debt' => null])
        ->and($lignes[$this->partant->id]['insurance'])->toBe(['state' => 'covered', 'until' => '2026-12-31'])
        ->and($reponse['kpis']['tenants'])->toBe(['total' => 2, 'leases' => 2, 'notice' => 1])
        ->and($reponse['kpis']['debt']['amount']['amount'])->toBe($du)
        ->and($reponse['kpis']['debt']['tenants'])->toBe(1)
        ->and($reponse['kpis']['punctuality']['since'])->toBe('2026-08-16')
        ->and($reponse['kpis']['punctuality']['percent'])->toBe(0)
        ->and($reponse['kpis']['without_insurance'])->toBe(1)
        ->and($reponse['facets']['mandants'])->toBe([['id' => $this->mandant->id, 'label' => $this->mandant->display_name]])
        ->and($reponse['facets']['debt']['situation']['in_debt'])->toBe(1)
        ->and($reponse['facets']['debt']['situation'])->toBe(['in_debt' => 1, 'over_one_rent' => 0, 'over_three_rents' => 0])
        ->and($reponse['facets']['debt']['age']['0_30'])->toBe(1);

    expect(ids(liste($this, '/tenants?view=former')))->toBe([$this->ancien->id])
        ->and(liste($this, '/tenants?view=former')['data'][0]['state'])->toBe('former')
        ->and(ids(liste($this, '/tenants?view=without_lease')))->toBe([$this->saisi->id])
        ->and(ids(liste($this, '/tenants?view=debt')))->toBe([$this->debiteur->id])
        ->and(ids(liste($this, '/tenants?view=notice')))->toBe([$this->partant->id])
        ->and(ids(liste($this, '/tenants?view=without_insurance')))->toBe([$this->debiteur->id])
        ->and(ids(liste($this, '/tenants?debt=in_debt&age=0_30')))->toBe([$this->debiteur->id])
        ->and(ids(liste($this, '/tenants?debt=over_one_rent')))->toBe([])
        ->and(ids(liste($this, "/tenants?amount_min={$du}&amount_max={$du}")))->toBe([$this->debiteur->id])
        ->and(ids(liste($this, '/tenants?amount_min='.($du + 1))))->toBe([])
        ->and(ids(liste($this, "/tenants?mandant={$this->mandant->id}")))->toBe([$this->debiteur->id])
        ->and(ids(liste($this, '/tenants?situation=notice')))->toBe([$this->partant->id])
        ->and(ids(liste($this, '/tenants?since_from=2026-02-01')))->toBe([])
        ->and(ids(liste($this, '/tenants?q='.rawurlencode($this->partant->display_name).'&search_in=name')))->toContain($this->partant->id)
        ->and(ids(liste($this, '/tenants?sort=debt&direction=desc'))[0])->toBe($this->debiteur->id);

    $page = liste($this, '/tenants?per_page=1&page=2');

    expect($page['meta'])->toBe(['page' => 2, 'per_page' => 1, 'total' => 2, 'last_page' => 2, 'as_of' => '2026-11-16'])
        ->and($page['data'])->toHaveCount(1);
});

it('signale le suivi du recouvrement d\'un dossier en plan d\'apurement', function (): void {
    DB::table('recovery_cases')->insert([
        'id' => (string) Str::uuid7(), 'organization_id' => $this->org->id, 'number' => 'REC-2026-1', 'lease_id' => $this->dette->id,
        'debtor_party_id' => $this->debiteur->id, 'status' => 'in_plan', 'currency' => 'EUR', 'opened_on' => '2026-11-01', 'created_at' => now(), 'updated_at' => now(),
    ]);

    $reponse = liste($this, '/tenants?follow_up=payment_plan');

    expect(ids($reponse))->toBe([$this->debiteur->id])
        ->and($reponse['data'][0]['follow_ups'])->toBe(['payment_plan'])
        ->and(liste($this, '/tenants')['facets']['debt']['follow_up'])->toBe(['payment_plan' => 1, 'procedure' => 0]);
});

it('donne la fiche d\'un locataire, avec ou sans bail', function (): void {
    $fiche = liste($this, "/tenants/{$this->debiteur->id}")['data'];

    expect($fiche)->toMatchArray(['id' => $this->debiteur->id, 'state' => 'unpaid', 'portal_active' => false, 'iban_last4' => null])
        ->and($fiche['punctuality']['on_time'])->toBe(0)
        ->and($fiche['punctuality']['total'])->toBeGreaterThan(0)
        ->and($fiche['installments']['total'])->toBeGreaterThan(0)
        ->and($fiche['installments']['paid'])->toBe(0)
        ->and($fiche['installments']['unpaid'])->toBe($fiche['debt']['installments'])
        ->and($fiche['leases'][0]['reference'])->toBe($this->dette->reference)
        ->and($fiche['counts'])->toBe(['leases' => 1, 'documents' => 0, 'messages' => 0])
        ->and(liste($this, "/tenants/{$this->saisi->id}")['data'])->toMatchArray(['state' => 'without_lease', 'lease' => null, 'installments' => null, 'leases' => []]);
});

it('compose la liste et la fiche des baux', function (): void {
    $du = C::du($this->org, $this->dette);
    $reponse = liste($this, '/leases');
    $lignes = collect($reponse['data'])->keyBy('id');

    expect($reponse['counts'])->toBe(['running' => 2, 'late' => 1, 'notice' => 1, 'to_revise' => 2, 'ended' => 1, 'upcoming' => 0, 'draft' => 0, 'archived' => 0, 'all' => 3])
        ->and($lignes[$this->dette->id])->toMatchArray(['state' => 'late', 'phase' => 'running', 'end_date' => '2028-12-31', 'next_revision_on' => '2027-01-01'])
        ->and($lignes[$this->dette->id]['tenants'])->toBe([['id' => $this->debiteur->id, 'display_name' => $this->debiteur->display_name]])
        ->and($lignes[$this->preavis->id])->toMatchArray(['state' => 'notice', 'departure_on' => '2027-02-01', 'end_date' => '2027-01-31'])
        ->and($reponse['kpis']['running'])->toMatchArray(['total' => 2])
        ->and($reponse['kpis']['ending']['count'])->toBe(1)
        ->and($reponse['kpis']['debt'])->toBe(['count' => 1, 'amount' => ['amount' => $du, 'currency' => 'EUR']])
        ->and(ids(liste($this, '/leases?view=ended')))->toBe([$this->fini->id])
        ->and(ids(liste($this, '/leases?view=late')))->toBe([$this->dette->id])
        ->and(ids(liste($this, '/leases?end_to=2027-01-31')))->toBe([$this->preavis->id])
        ->and(ids(liste($this, "/leases?tenant={$this->debiteur->id}")))->toBe([$this->dette->id])
        ->and(ids(liste($this, '/leases?q='.$this->preavis->reference.'&search_in=reference')))->toBe([$this->preavis->id]);

    expect($reponse['kpis']['revisions']['count'])->toBe(2)
        ->and($reponse['kpis']['revisions']['leases'][0]['on'])->toBe('2027-01-01');

    $fiche = liste($this, "/leases/{$this->dette->id}")['data'];

    expect($fiche)->toMatchArray(['state' => 'late', 'notice' => null, 'deposit_held' => ['amount' => 0, 'currency' => 'EUR']])
        ->and($fiche['tenants'][0]['portal_active'])->toBeFalse()
        ->and($fiche['mandate']['reference'])->toBe($this->mandat->reference)
        ->and($fiche['rent']['total']['amount'])->toBe(70000)
        ->and($fiche['installments']['unpaid'])->toBeGreaterThan(0)
        ->and($fiche['counts'])->toBe(['documents' => 0, 'inspections' => 0])
        ->and(liste($this, "/leases/{$this->preavis->id}")['data']['notice'])->toMatchArray(['given_by' => 'tenant', 'months' => 3]);
});

it('date le dernier encaissement des échéances soldées', function (): void {
    $premiere = C::echeances($this->org, $this->dette)[0];
    C::payer($this, $this->org, $this->dette, 70000)->assertCreated();

    $fiche = liste($this, "/leases/{$this->dette->id}")['data'];

    expect($fiche['installments']['paid'])->toBe(1)
        ->and($fiche['installments']['settled_on'])->toBe([$premiere->id => '2026-11-16'])
        ->and($fiche['last_payment'])->toBe(['received_on' => '2026-11-16', 'amount' => ['amount' => 70000, 'currency' => 'EUR']]);
});

it('liste les congés enregistrés et les demandes à valider', function (): void {
    $demande = demander($this, $this->dette, $this->debiteur);
    $reponse = liste($this, '/notices');

    expect($reponse['counts'])->toBe(['current' => 1, 'to_validate' => 1, 'done' => 0, 'all' => 2])
        ->and(ids($reponse))->toBe([$this->preavis->id])
        ->and($reponse['data'][0])->toMatchArray(['state' => 'in_progress', 'received_on' => '2026-11-01', 'departure_on' => '2027-02-01', 'notice_months' => 3, 'exit_inspection' => null])
        ->and($reponse['kpis']['current'])->toBe(['count' => 1, 'last_departure_on' => '2027-02-01'])
        ->and($reponse['kpis']['to_validate'])->toBe(['count' => 1, 'first_tenant' => $this->debiteur->display_name])
        ->and($reponse['kpis']['listings_to_publish']['count'])->toBe(1)
        ->and($reponse['kpis']['inspections_to_plan'])->toBe(['count' => 1]);

    $aValider = liste($this, '/notices?view=to_validate')['data'][0];

    expect($aValider)->toMatchArray(['id' => $demande, 'notice_request_id' => $demande, 'state' => 'to_validate', 'departure_on' => '2027-02-20', 'reason_key' => 'ordinary', 'notice_months' => 3]);

    $sortie = etatDesLieuxDuBail($this, $this->preavis, 'exit');
    $apres = liste($this, '/notices');

    expect($apres['data'][0]['exit_inspection']['id'])->toBe($sortie)
        ->and($apres['kpis']['inspections_to_plan'])->toBe(['count' => 0])
        ->and(ids(liste($this, '/notices?departure_to=2027-01-01')))->toBe([])
        ->and(ids(liste($this, "/notices?mandant={$this->mandant->id}&view=all")))->toBe([$demande])
        ->and(ids(liste($this, "/notices?lease={$this->preavis->id}&view=all")))->toBe([$this->preavis->id])
        ->and(ids(liste($this, "/notices?lease={$this->dette->id}&view=all")))->toBe([$demande]);
});

it('liste les états des lieux de toute l\'organisation', function (): void {
    $signe = etatDesLieuxDuBail($this, $this->preavis, 'exit', [['name' => 'Awa Diallo', 'capacity' => 'agent', 'date' => '2026-11-16']]);
    $brut = etatDesLieuxDuBail($this, $this->dette, 'entry');

    $reponse = liste($this, '/inspections');
    $lignes = collect($reponse['data'])->keyBy('id');

    expect($reponse['counts'])->toBe(['all' => 2, 'signed' => 1, 'unsigned' => 1])
        ->and($lignes[$signe])->toMatchArray(['kind' => 'exit', 'state' => 'signed', 'signatories' => 1, 'performed_by' => 'agent', 'published_on' => null])
        ->and($lignes[$signe]['recorded_by']['name'])->toBe(L::titulaire($this->org)->name)
        ->and($lignes[$brut]['tenants'][0]['id'])->toBe($this->debiteur->id)
        ->and(json_encode($reponse['data']))->not->toContain('Awa Diallo","capacity')
        ->and(ids(liste($this, '/inspections?view=signed')))->toBe([$signe])
        ->and(ids(liste($this, '/inspections?kind=entry')))->toBe([$brut])
        ->and(ids(liste($this, "/inspections?lease={$this->dette->id}")))->toBe([$brut])
        ->and(ids(liste($this, '/inspections?published=1')))->toBe([])
        ->and(liste($this, '/inspections?published=0')['counts']['all'])->toBe(2);
});

it('garde un nombre de requêtes constant quand le portefeuille grossit', function (): void {
    $this->withoutMiddleware(ThrottleRequests::class);
    demander($this, $this->dette, $this->debiteur);
    etatDesLieuxDuBail($this, $this->preavis, 'exit');
    etatDesLieuxDuBail($this, $this->dette, 'entry');

    $compter = function (string $chemin): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(R::url($this->org, $chemin))->assertOk();
        DB::disableQueryLog();

        return count(DB::getQueryLog());
    };
    $chemins = chemins($this);
    $compter($chemins[0]);
    $avant = array_map($compter, $chemins);

    foreach (range(1, 8) as $i) {
        ['bail' => $bail, 'lot' => $lot, 'locataire' => $locataire] = C::bail($this->org);
        M::actif($this->org, $lot, $this->mandant);
        C::generer($this->org, $bail);
        demander($this, $bail, $locataire);
        etatDesLieuxDuBail($this, $bail, 'entry');
    }

    expect(array_map($compter, $chemins))->toBe($avant);
});
