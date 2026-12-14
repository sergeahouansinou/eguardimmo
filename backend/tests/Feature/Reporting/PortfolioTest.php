<?php

declare(strict_types=1);

use App\Modules\Leases\Models\Lease;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Properties\Models\Unit;
use Illuminate\Http\UploadedFile;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as LR;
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
    ['bail' => $this->bail, 'lot' => $this->loue, 'locataire' => $this->locataire] = C::bail($this->org);
    $this->mandant = L::dans($this->org, fn () => M::partie($this->org));
    $this->mandat = M::actif($this->org, $this->loue, $this->mandant, ['ends_on' => '2026-12-31']);
    $site = P::site($this->org, ['address' => ['line1' => '3 quai Saint-Antoine', 'postal_code' => '69002', 'city' => 'Lyon', 'country' => 'FR']]);
    $this->vacant = P::lot($this->org, $site, 'apartment', ['reference' => 'LYON-1', 'characteristics' => ['rooms' => 2]]);
    L::dans($this->org, fn () => Unit::query()->whereKey($this->loue->id)->update(['reference' => 'APT-12']));
    C::emises($this->org, $this->bail, $this);
});

function parc(object $test, string $requete = ''): array
{
    return $test->getJson(R::url($test->org, "/portfolio{$requete}"))->assertOk()->json();
}

function references(array $reponse): array
{
    return array_column(array_column($reponse['data'], 'unit'), 'reference');
}

it('exige un jeton et la bonne organisation, et s\'ouvre à chaque rôle de l\'équipe', function (): void {
    $chemins = ['/portfolio', "/portfolio/{$this->loue->id}"];
    $autre = C::organisation();
    auth()->forgetGuards();

    foreach ($chemins as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertUnauthorized();
    }

    foreach (MemberRole::cases() as $role) {
        P::changerDeCompte($this, L::membre($this->org, $role));

        foreach ($chemins as $chemin) {
            $this->getJson(R::url($this->org, $chemin))->assertOk();
        }
    }

    P::changerDeCompte($this, L::titulaire($autre));

    foreach ($chemins as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }

    $this->getJson(R::url($autre, "/portfolio/{$this->loue->id}"))->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    expect($this->getJson(R::url($autre, '/portfolio'))->assertOk()->json('data'))->toBe([]);
});

it('refuse un jeton opérateur, sert un particulier et ne se met pas en cache', function (): void {
    $this->getJson(R::url($this->org, "/portfolio/{$this->loue->id}"))->assertOk()->assertHeader('Cache-Control', 'no-store, private');

    $membre = L::membre($this->org, MemberRole::Owner);
    X::changer();
    $this->withToken(X::jetonOperateur($membre))->getJson(R::url($this->org, "/portfolio/{$this->loue->id}"))
        ->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');

    $perso = C::organisation(OrganizationKind::Individual, 'Mon patrimoine');
    $lot = L::lot($perso);
    X::changer();
    $this->withHeaders(['Authorization' => ''])->actingAs(L::titulaire($perso));
    $this->getJson(R::url($perso, "/portfolio/{$lot->id}"))->assertOk()->assertJsonPath('data.mandate', null);
});

it('compose le loyer, la dette, le locataire, le mandat, les compteurs et les indicateurs', function (): void {
    $reponse = parc($this);
    $lignes = collect($reponse['data'])->keyBy('unit.reference');
    $loue = $lignes['APT-12'];
    $du = C::du($this->org, $this->bail);

    expect($loue['rent'])->toMatchArray([
        'rent' => ['amount' => 65000, 'currency' => 'EUR'],
        'charges' => ['amount' => 5000, 'currency' => 'EUR'],
        'total' => ['amount' => 70000, 'currency' => 'EUR'],
    ])
        ->and($du)->toBeGreaterThan(0)
        ->and($loue['debt']['amount']['amount'])->toBe($du)
        ->and($loue['debt']['days_late'])->toBeGreaterThan(0)
        ->and($loue['state'])->toBe('debt')
        ->and($loue['occupancy'])->toBe('rented')
        ->and($loue['lease']['letting'])->toBe('unfurnished')
        ->and($loue['lease']['end_date'])->toBe('2028-12-31')
        ->and($loue['tenants'])->toBe([['id' => $this->locataire->id, 'display_name' => $this->locataire->display_name]])
        ->and($loue['mandate']['mandant']['display_name'])->toBe($this->mandant->display_name)
        ->and($loue['mandate']['end_date'])->toBe('2026-12-30')
        ->and($loue['mandate']['to_renew'])->toBeTrue()
        ->and($loue['mandate']['fee']['basis_points'])->toBe(700);

    expect($lignes['LYON-1'])->toMatchArray(['occupancy' => 'vacant', 'state' => 'vacant', 'lease' => null, 'mandate' => null, 'rent' => null, 'debt' => null, 'tenants' => []])
        ->and($lignes['LYON-1']['unit']['characteristics'])->toBe(['rooms' => 2]);

    expect($reponse['counts'])->toBe(['all' => 2, 'debt' => 1, 'notice' => 0, 'vacant' => 1, 'mandate_renewal' => 1])
        ->and($reponse['meta'])->toBe(['page' => 1, 'per_page' => 25, 'total' => 2, 'last_page' => 1, 'as_of' => '2026-11-16'])
        ->and($reponse['kpis']['units'])->toBe(['total' => 2, 'rented' => 1, 'vacant' => 1, 'under_mandate' => 1, 'mandants' => 1])
        ->and($reponse['kpis']['debt'])->toBe(['amount' => ['amount' => $du, 'currency' => 'EUR'], 'units' => 1])
        ->and($reponse['kpis']['month']['month'])->toBe('2026-11')
        ->and($reponse['kpis']['month']['rent_called']['amount'])->toBeGreaterThan(0)
        ->and($reponse['facets']['cities'])->toContain('Lyon')
        ->and($reponse['facets']['mandants'])->toBe([['id' => $this->mandant->id, 'label' => $this->mandant->display_name]])
        ->and($reponse['facets']['tenants'])->toBe([['id' => $this->locataire->id, 'label' => $this->locataire->display_name]]);
});

it('donne la couverture et le nombre de photos, et ignore les lots archivés', function (): void {
    Storage::fake('documents');
    $url = P::url($this->org, "/units/{$this->vacant->id}/photos");
    $envoyer = fn (string $nom): string => $this->post($url, ['photo' => UploadedFile::fake()->image($nom, 32, 32)], ['Accept' => 'application/json'])->assertCreated()->json('data.id');
    $envoyer('salon.jpg');
    $seconde = $envoyer('cuisine.png');
    $this->patchJson("{$url}/{$seconde}", ['is_cover' => true])->assertOk();
    $lot = P::lot($this->org, P::site($this->org), 'apartment', ['reference' => 'ARCHIVE', 'archived_at' => now()]);

    $reponse = parc($this, '?sort=reference');

    expect(references($reponse))->toBe(['APT-12', 'LYON-1'])
        ->and($reponse['data'][1]['unit']['cover_photo_id'])->toBe($seconde)
        ->and($reponse['data'][1]['unit']['photo_count'])->toBe(2)
        ->and($reponse['data'][0]['unit']['photo_count'])->toBe(0)
        ->and($this->getJson(R::url($this->org, "/portfolio/{$lot->id}"))->assertOk()->json('data.unit.is_archived'))->toBeTrue();
});

it('suit le préavis, la location meublée et l\'annexe sans compter deux fois le loyer', function (): void {
    $annexe = L::lot($this->org);
    LR::occuper($this->org, $this->bail, $annexe, ['valid_from' => '2026-01-01', 'is_main' => false]);
    L::dans($this->org, fn () => Lease::query()->whereKey($this->bail->id)->update([
        'regime_key' => 'fr.residential.furnished', 'notice_received_on' => '2026-11-01', 'notice_given_by' => 'tenant',
        'notice_departure_on' => '2027-02-01', 'termination_reason' => 'notice',
    ]));

    $reponse = parc($this);
    $lignes = collect($reponse['data'])->keyBy('unit.id');

    expect($lignes[$this->loue->id])->toMatchArray(['occupancy' => 'notice', 'state' => 'debt'])
        ->and($lignes[$this->loue->id]['lease']['departure_on'])->toBe('2027-02-01')
        ->and($lignes[$annexe->id])->toMatchArray(['occupancy' => 'notice', 'rent' => null, 'debt' => null])
        ->and($lignes[$annexe->id]['lease']['is_main_unit'])->toBeFalse()
        ->and($reponse['counts'])->toMatchArray(['all' => 3, 'debt' => 1, 'notice' => 2])
        ->and($reponse['kpis']['debt']['units'])->toBe(1)
        ->and(references(parc($this, '?letting=furnished&debt=1')))->toBe(['APT-12']);
});

it('filtre, cherche, trie et pagine côté serveur', function (): void {
    expect(references(parc($this, '?view=debt')))->toBe(['APT-12'])
        ->and(references(parc($this, '?view=vacant')))->toBe(['LYON-1'])
        ->and(references(parc($this, '?view=notice')))->toBe([])
        ->and(references(parc($this, '?view=mandate_renewal')))->toBe(['APT-12'])
        ->and(references(parc($this, '?city=lyon')))->toBe(['LYON-1'])
        ->and(references(parc($this, '?debt=0')))->toBe(['LYON-1'])
        ->and(references(parc($this, '?debt=1')))->toBe(['APT-12'])
        ->and(references(parc($this, '?letting=unfurnished')))->toBe(['APT-12'])
        ->and(references(parc($this, '?letting=furnished')))->toBe([])
        ->and(references(parc($this, "?mandant={$this->mandant->id}")))->toBe(['APT-12'])
        ->and(references(parc($this, "?tenant={$this->locataire->id}")))->toBe(['APT-12'])
        ->and(references(parc($this, "?unit_type={$this->vacant->unit_type_term_id}&sort=reference")))->toBe(['APT-12', 'LYON-1'])
        ->and(references(parc($this, "?property={$this->vacant->property_id}")))->toBe(['LYON-1'])
        ->and(references(parc($this, '?q=quai')))->toBe(['LYON-1'])
        ->and(references(parc($this, '?q=quai&search_in=unit')))->toBe([])
        ->and(references(parc($this, '?q='.rawurlencode($this->mandat->reference).'&search_in=reference')))->toBe(['APT-12'])
        ->and(references(parc($this, '?q='.rawurlencode($this->locataire->display_name).'&search_in=tenant')))->toBe(['APT-12'])
        ->and(references(parc($this, '?sort=rent&direction=desc')))->toBe(['APT-12', 'LYON-1'])
        ->and(references(parc($this, '?sort=rent&direction=asc')))->toBe(['APT-12', 'LYON-1'])
        ->and(references(parc($this, '?sort=address')))->toBe(['LYON-1', 'APT-12'])
        ->and(references(parc($this, '?sort=address&direction=desc')))->toBe(['APT-12', 'LYON-1']);

    $page = parc($this, '?sort=reference&per_page=1&page=2');

    expect(references($page))->toBe(['LYON-1'])
        ->and($page['meta'])->toMatchArray(['page' => 2, 'per_page' => 1, 'total' => 2, 'last_page' => 2])
        ->and($page['counts']['all'])->toBe(2)
        ->and(parc($this, '?city=lyon')['counts'])->toBe(['all' => 1, 'debt' => 0, 'notice' => 0, 'vacant' => 1, 'mandate_renewal' => 0]);
});

it('refuse les paramètres hors liste blanche', function (): void {
    foreach (['sort=iban', 'view=autre', 'direction=up', 'per_page=101', 'page=0', 'letting=both', 'mandant=1', 'search_in=email', 'q='.str_repeat('a', 101)] as $requete) {
        $this->getJson(R::url($this->org, "/portfolio?{$requete}"))->assertUnprocessable();
    }
});

it('montre à un membre à périmètre limité le même parc que la liste des lots', function (): void {
    $membre = L::membre($this->org, MemberRole::Manager);
    L::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $membre->id)->update(['scope_type' => 'selected']));
    P::changerDeCompte($this, $membre);
    $lots = $this->getJson("/api/v1/org/{$this->org->id}/units?status=active")->assertOk()->json('data.*.id');

    expect(array_column(array_column(parc($this)['data'], 'unit'), 'id'))->toEqualCanonicalizing($lots);
});

it('détaille un lot : encaissé du mois, dépôt détenu et compteurs d\'onglets', function (): void {
    C::payer($this, $this->org, $this->bail, 30000)->assertCreated();

    $fiche = $this->getJson(R::url($this->org, "/portfolio/{$this->loue->id}"))->assertOk()->json('data');

    expect($fiche['unit']['reference'])->toBe('APT-12')
        ->and($fiche['month'])->toBe(['month' => '2026-11', 'collected' => ['amount' => 30000, 'currency' => 'EUR'], 'last_payment_on' => '2026-11-16'])
        ->and($fiche['deposit_held'])->toBe(['amount' => 0, 'currency' => 'EUR'])
        ->and($fiche['counts'])->toBe(['payments' => 1, 'documents' => 0, 'interventions' => 0])
        ->and($fiche['debt']['amount']['amount'])->toBe(C::du($this->org, $this->bail));

    $vide = $this->getJson(R::url($this->org, "/portfolio/{$this->vacant->id}"))->assertOk()->json('data');

    expect($vide)->toMatchArray(['occupancy' => 'vacant', 'deposit_held' => null, 'rent' => null])
        ->and($vide['counts'])->toBe(['payments' => 0, 'documents' => 0, 'interventions' => 0]);
});

it('fait un nombre de requêtes qui ne dépend pas du nombre de lots', function (): void {
    $this->withoutMiddleware(ThrottleRequests::class);
    $mesurer = function (): int {
        parc($this);
        DB::flushQueryLog();
        DB::enableQueryLog();
        parc($this);
        $n = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $n;
    };
    $un = $mesurer();

    for ($i = 0; $i < 10; $i++) {
        ['bail' => $bail, 'lot' => $lot] = C::bail($this->org);
        M::actif($this->org, $lot, $this->mandant);
        C::emises($this->org, $bail, $this);
    }

    expect(parc($this)['meta']['total'])->toBe(12)
        ->and(parc($this)['kpis']['debt']['units'])->toBe(11)
        ->and($mesurer())->toBe($un);
});
