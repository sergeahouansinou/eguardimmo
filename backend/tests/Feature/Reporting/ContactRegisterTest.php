<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\ContactPoint;
use App\Modules\Parties\Models\Party;
use App\Modules\Parties\Models\PartyContactCategory;
use App\Modules\Properties\Models\PropertyContact;
use App\Modules\Properties\Models\Unit;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as LR;
use Tests\Feature\Mandates\MandatesContext as M;
use Tests\Feature\Mandates\MandatesSecurityContext as X;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    ['bail' => $this->bail, 'lot' => $this->lot, 'locataire' => $this->locataire] = C::bail($this->org);
    $this->nommer = fn (Party $partie, string $nom): Party => L::dans($this->org, function () use ($partie, $nom): Party {
        Party::query()->whereKey($partie->id)->update(['display_name' => $nom]);

        return $partie;
    });
    ($this->nommer)($this->locataire, 'Locataire Exclu');
    $this->mandant = ($this->nommer)(L::partie($this->org), 'Mandant Exclu');
    M::actif($this->org, $this->lot, $this->mandant, ['ends_on' => '2027-12-31']);

    $categorie = fn (Party $partie, string $cle) => L::dans($this->org, fn () => PartyContactCategory::query()->create([
        'party_id' => $partie->id, 'contact_category_term_id' => L::terme('contact_category', $cle)->id,
    ]));
    $this->artisan = ($this->nommer)(L::partie($this->org), 'Atelier Bois');
    $categorie($this->artisan, 'craftsman');
    $this->syndic = ($this->nommer)(L::partie($this->org), 'Cabinet Syndic');
    $categorie($this->syndic, 'syndic');
    $this->garant = ($this->nommer)(L::partie($this->org), 'Gérard Garant');
    LR::lier($this->org, $this->bail, $this->garant, ['role' => 'guarantor', 'valid_from' => '2026-01-01']);
    $this->libre = ($this->nommer)(L::partie($this->org), 'Simone Libre');

    L::dans($this->org, function (): void {
        Party::query()->whereKey($this->artisan->id)->update(['profession' => 'Plombier']);
        ContactPoint::query()->create(['party_id' => $this->artisan->id, 'type' => 'phone', 'value' => '+33612345678', 'is_primary' => true]);
        ContactPoint::query()->create(['party_id' => $this->artisan->id, 'type' => 'email', 'value' => 'atelier@exemple.test', 'is_primary' => true]);
        PropertyContact::query()->create(['property_id' => Unit::query()->findOrFail($this->lot->id)->property_id, 'unit_id' => $this->lot->id, 'party_id' => $this->artisan->id]);
    });

    $this->actingAs(L::titulaire($this->org));
});

function annuaire(object $test, string $requete = ''): array
{
    return $test->getJson(R::url($test->org, "/contacts{$requete}"))->assertOk()->json();
}

function contacts(array $reponse): array
{
    return array_column($reponse['data'], 'display_name');
}

it('liste l\'annuaire avec catégories, coordonnées, biens suivis et compteurs d\'onglets', function (): void {
    $reponse = annuaire($this);
    [$artisan, $syndic, $garant] = $reponse['data'];

    expect(contacts($reponse))->toBe(['Atelier Bois', 'Cabinet Syndic', 'Gérard Garant', 'Simone Libre'])
        ->and($reponse['counts'])->toBe(['all' => 4, 'craftsman' => 1, 'syndic' => 1, 'guarantor' => 1, 'other' => 1])
        ->and($reponse['meta'])->toMatchArray(['total' => 4, 'last_page' => 1])
        ->and($artisan)->toMatchArray([
            'profession' => 'Plombier', 'phone' => '+33612345678', 'email' => 'atelier@exemple.test', 'is_guarantor' => false,
            'properties' => ['count' => 1, 'label' => $this->lot->reference],
        ])
        ->and($artisan['categories'][0])->toMatchArray(['key' => 'craftsman', 'label' => 'Artisan', 'semantic_key' => 'craftsman'])
        ->and($syndic['properties'])->toBe(['count' => 0, 'label' => null])
        ->and($garant['is_guarantor'])->toBeTrue()
        ->and($garant['properties'])->toBe(['count' => 1, 'label' => $this->lot->reference])
        ->and($reponse['facets']['professions'])->toBe(['Plombier'])
        ->and($reponse['facets']['properties'])->toHaveCount(1)
        ->and(array_column($reponse['facets']['categories'], 'label'))->toBe(['Artisan', 'Syndic'])
        ->and(annuaire($this, '?scope=all')['meta']['total'])->toBe(6);
});

it('filtre, cherche, trie et pagine', function (): void {
    $bien = L::dans($this->org, fn (): string => Unit::query()->findOrFail($this->lot->id)->property_id);
    $categorie = L::terme('contact_category', 'syndic')->id;

    expect(contacts(annuaire($this, '?view=craftsman')))->toBe(['Atelier Bois'])
        ->and(contacts(annuaire($this, '?view=syndic')))->toBe(['Cabinet Syndic'])
        ->and(contacts(annuaire($this, '?view=guarantor')))->toBe(['Gérard Garant'])
        ->and(contacts(annuaire($this, '?view=other')))->toBe(['Simone Libre'])
        ->and(contacts(annuaire($this, "?category={$categorie}")))->toBe(['Cabinet Syndic'])
        ->and(contacts(annuaire($this, "?property={$bien}")))->toBe(['Atelier Bois', 'Gérard Garant'])
        ->and(contacts(annuaire($this, '?profession=Plombier')))->toBe(['Atelier Bois'])
        ->and(contacts(annuaire($this, '?q=syndic')))->toBe(['Cabinet Syndic'])
        ->and(contacts(annuaire($this, '?q='.urlencode('06 12 34'))))->toBe(['Atelier Bois'])
        ->and(contacts(annuaire($this, '?q=atelier@&search_in=email')))->toBe(['Atelier Bois'])
        ->and(contacts(annuaire($this, '?q=atelier@&search_in=name')))->toBe([])
        ->and(contacts(annuaire($this, '?direction=desc'))[0])->toBe('Simone Libre')
        ->and(contacts(annuaire($this, '?sort=profession'))[0])->toBe('Atelier Bois')
        ->and(contacts(annuaire($this, '?per_page=3&page=2')))->toBe(['Simone Libre'])
        ->and(contacts(annuaire($this, '?status=archived')))->toBe([]);
});

it('ne montre au comptable ni les cautions ni leurs biens', function (): void {
    P::changerDeCompte($this, L::membre($this->org, MemberRole::Accountant));

    $reponse = annuaire($this);
    $bien = L::dans($this->org, fn (): string => Unit::query()->findOrFail($this->lot->id)->property_id);

    expect($reponse['counts']['guarantor'])->toBe(0)
        ->and(array_column($reponse['data'], 'is_guarantor'))->not->toContain(true)
        ->and(contacts(annuaire($this, '?view=guarantor')))->toBe([])
        ->and(contacts(annuaire($this, "?property={$bien}")))->toBe(['Atelier Bois']);
});

it('exige un jeton, la bonne organisation et des paramètres en liste blanche', function (): void {
    $autre = C::organisation(nom: 'Autre agence');

    foreach (['?view=autre', '?scope=public', '?sort=email', '?category=1', '?search_in=iban', '?per_page=101'] as $requete) {
        $this->getJson(R::url($this->org, "/contacts{$requete}"))->assertUnprocessable();
    }

    auth()->forgetGuards();
    $this->getJson(R::url($this->org, '/contacts'))->assertUnauthorized();

    P::changerDeCompte($this, L::titulaire($autre));
    $this->getJson(R::url($this->org, '/contacts'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    $vide = $this->getJson(R::url($autre, '/contacts?scope=all'))->assertOk()->json();
    expect($vide['data'])->toBe([])->and($vide['facets'])->toBe(['categories' => [], 'properties' => [], 'professions' => []]);

    $membre = L::membre($this->org, MemberRole::Owner);
    X::changer();
    $this->withToken(X::jetonOperateur($membre))->getJson(R::url($this->org, '/contacts'))
        ->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});
