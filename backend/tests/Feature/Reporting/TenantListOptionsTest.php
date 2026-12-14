<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Tests\Feature\Invoicing\InvoicingContext as I;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    config(['invoicing.gotenberg.url' => 'http://gotenberg.test']);
    $this->org = C::organisation();
    I::identite($this->org);

    ['lot' => $lot, 'locataire' => $this->gere] = C::bail($this->org);
    $this->mandant = L::dans($this->org, fn () => M::partie($this->org));
    M::actif($this->org, $lot, $this->mandant, ['ends_on' => '2027-12-31']);
    ['locataire' => $this->direct] = C::bail($this->org);
    $this->actingAs(L::titulaire($this->org));
});

function lus(object $test, string $chemin): array
{
    return array_column($test->getJson(R::url($test->org, $chemin))->assertOk()->json('data'), 'id');
}

it('filtre les locataires par type de partie', function (): void {
    expect(lus($this, '/tenants?kind=person'))->toContain($this->gere->id, $this->direct->id)
        ->and(lus($this, '/tenants?kind=company'))->toBe([]);
});

it('trie par mandant et par logement, les valeurs absentes en fin', function (): void {
    expect(lus($this, '/tenants?sort=mandant'))->toBe([$this->gere->id, $this->direct->id])
        ->and(lus($this, '/tenants?sort=mandant&direction=desc'))->toBe([$this->gere->id, $this->direct->id])
        ->and(array_reverse(lus($this, '/tenants?sort=unit&direction=desc')))->toBe(lus($this, '/tenants?sort=unit'));
});

it('refuse une valeur hors liste et un appel sans jeton', function (): void {
    $this->getJson(R::url($this->org, '/tenants?kind=trust'))->assertUnprocessable();

    $autre = C::organisation();
    P::changerDeCompte($this, L::titulaire($autre));
    $this->getJson(R::url($this->org, '/tenants?kind=person'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    P::changerDeCompte($this, L::membre($this->org, MemberRole::Accountant));
    $this->getJson(R::url($this->org, '/tenants?sort=unit'))->assertOk();

    auth()->forgetGuards();
    $this->getJson(R::url($this->org, '/tenants?kind=person'))->assertUnauthorized();
});

it('réunit les dettes et les préavis dans la vue à suivre', function (): void {
    $reponse = $this->getJson(R::url($this->org, '/tenants?view=to_follow'))->assertOk();
    $dette = lus($this, '/tenants?view=debt');
    $preavis = lus($this, '/tenants?view=notice');

    expect(lus($this, '/tenants?view=to_follow'))->toEqualCanonicalizing(array_values(array_unique([...$dette, ...$preavis])))
        ->and($reponse->json('counts.to_follow'))->toBe(count(array_unique([...$dette, ...$preavis])));
});
