<?php

declare(strict_types=1);

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Documents\Data\DocumentSubject;
use App\Modules\Documents\PublicApi\Certificates;
use App\Modules\Leases\Models\Lease;
use App\Modules\Leases\Models\LeaseInsuranceReminder;
use App\Modules\Leases\Models\LeaseInsuranceSubmission;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Parties\Models\Party;
use App\Modules\Properties\Models\Unit;
use Carbon\CarbonImmutable;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Mandates\MandatesSecurityContext as X;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    $nommer = function (array $dossier, string $nom): array {
        L::dans($this->org, fn () => Party::query()->whereKey($dossier['locataire']->id)->update(['display_name' => $nom]));

        return $dossier;
    };
    $couvrir = fn (array $dossier, string $fin) => L::dans($this->org, fn () => app(Certificates::class)->record(
        new DocumentSubject('lease', $dossier['bail']->id), CertificateTypeSemantic::HomeInsurance, CarbonImmutable::parse('2026-01-01'), CarbonImmutable::parse($fin), null,
    ));

    $this->conforme = $nommer(C::bail($this->org), 'Alice Martin');
    $this->proche = $nommer(C::bail($this->org), 'Bruno Petit');
    $this->manquant = $nommer(C::bail($this->org), 'Chloé Durand');
    $this->fini = $nommer(C::bail($this->org, ['starts_on' => '2025-01-01', 'ends_on' => '2026-06-01', 'signed_on' => '2024-12-15']), 'Denis Roux');
    $this->commerce = $nommer(C::bail($this->org), 'Boutique Alpha');
    L::dans($this->org, fn () => Unit::query()->whereKey($this->commerce['lot']->id)->update(['unit_type_term_id' => L::terme('unit_type', 'commercial_premises')->id]));

    $couvrir($this->conforme, '2027-11-01');
    $couvrir($this->proche, '2026-12-01');
    $this->actingAs(L::titulaire($this->org));
});

function assurances(object $test, string $requete = ''): array
{
    return $test->getJson(R::url($test->org, "/insurances{$requete}"))->assertOk()->json();
}

function locatairesDe(array $reponse): array
{
    return array_map(fn (array $ligne): string => $ligne['tenants'][0]['display_name'], $reponse['data']);
}

it('liste les logements loués avec leur état, les indicateurs et les compteurs d\'onglets', function (): void {
    $reponse = assurances($this);

    expect(locatairesDe($reponse))->toBe(['Alice Martin', 'Bruno Petit', 'Chloé Durand'])
        ->and(array_column($reponse['data'], 'state'))->toBe(['conforming', 'expiring', 'missing'])
        ->and(array_column($reponse['data'], 'ends_on'))->toBe(['2027-11-01', '2026-12-01', null])
        ->and($reponse['counts'])->toBe(['to_process' => 2, 'all' => 3])
        ->and($reponse['meta'])->toMatchArray(['page' => 1, 'per_page' => 25, 'total' => 3, 'last_page' => 1, 'as_of' => '2026-11-16'])
        ->and($reponse['kpis'])->toMatchArray(['total' => 3, 'conforming' => 1, 'reminders_this_month' => 0, 'pending_submissions' => 0])
        ->and($reponse['kpis']['missing'])->toBe(['count' => 1, 'names' => ['Chloé Durand'], 'lease_ids' => [$this->manquant['bail']->id]])
        ->and($reponse['kpis']['expiring'])->toBe(['count' => 1, 'names' => ['Bruno Petit'], 'days' => 30])
        ->and($reponse['data'][0]['unit']['reference'])->toBe($this->conforme['lot']->reference)
        ->and($reponse['facets']['properties'])->toHaveCount(3);

    expect(assurances($this, '/summary')['data'])->toBe(['total' => 3, 'conforming' => 1, 'missing' => 1, 'expiring' => 1, 'to_process' => 2, 'pending_submissions' => 0]);
});

it('filtre, trie, cherche et pagine en base', function (): void {
    expect(locatairesDe(assurances($this, '?view=to_process')))->toBe(['Bruno Petit', 'Chloé Durand'])
        ->and(locatairesDe(assurances($this, '?state=expiring')))->toBe(['Bruno Petit'])
        ->and(locatairesDe(assurances($this, '?ends_from=2027-01-01')))->toBe(['Alice Martin'])
        ->and(locatairesDe(assurances($this, '?ends_to=2026-12-01')))->toBe(['Bruno Petit'])
        ->and(locatairesDe(assurances($this, '?q=bruno')))->toBe(['Bruno Petit'])
        ->and(locatairesDe(assurances($this, '?q=bruno&search_in=property')))->toBe([])
        ->and(locatairesDe(assurances($this, '?q='.urlencode($this->manquant['lot']->reference).'&search_in=property')))->toBe(['Chloé Durand'])
        ->and(locatairesDe(assurances($this, '?q=%25')))->toBe([])
        ->and(locatairesDe(assurances($this, '?sort=ends_on&direction=desc')))->toBe(['Alice Martin', 'Bruno Petit', 'Chloé Durand']);

    $bien = L::dans($this->org, fn (): string => Unit::query()->findOrFail($this->proche['lot']->id)->property_id);
    $page = assurances($this, '?per_page=2&page=2');

    expect(locatairesDe(assurances($this, "?property={$bien}")))->toBe(['Bruno Petit'])
        ->and(locatairesDe($page))->toBe(['Chloé Durand'])
        ->and($page['meta'])->toMatchArray(['total' => 3, 'last_page' => 2]);
});

it('signale le dépôt à vérifier, le refus, l\'assureur chiffré et la dernière relance', function (): void {
    $depot = fn (Lease $bail, string $statut, string $assureur) => L::dans($this->org, fn () => LeaseInsuranceSubmission::factory()->create([
        'lease_id' => $bail->id, 'status' => $statut, 'insurer' => $assureur,
    ])->id);
    $depot($this->conforme['bail'], 'accepted', 'Assureur Soleil');
    $enAttente = $depot($this->conforme['bail'], 'pending', 'Autre');
    $depot($this->manquant['bail'], 'rejected', 'Assureur Refusé');
    L::dans($this->org, fn () => LeaseInsuranceReminder::query()->create([
        'lease_id' => $this->manquant['bail']->id, 'sent_by_user_id' => L::titulaire($this->org)->id, 'sent_at' => '2026-11-14 09:00:00',
    ]));

    $reponse = assurances($this);
    [$alice, , $chloe] = $reponse['data'];

    expect($alice)->toMatchArray(['insurer' => 'Assureur Soleil', 'state' => 'conforming', 'pending_submission_id' => $enAttente, 'rejected' => false])
        ->and($chloe)->toMatchArray(['insurer' => null, 'state' => 'missing', 'rejected' => true, 'remind_available_on' => '2026-11-21'])
        ->and($reponse['counts']['to_process'])->toBe(3)
        ->and($reponse['kpis'])->toMatchArray(['reminders_this_month' => 1, 'pending_submissions' => 1])
        ->and(locatairesDe(assurances($this, '?q=soleil')))->toBe(['Alice Martin'])
        ->and(locatairesDe(assurances($this, '?q=soleil&search_in=tenant')))->toBe([]);
});

it('exige un jeton, un rôle d\'équipe et la bonne organisation', function (): void {
    $autre = C::organisation(nom: 'Autre agence');
    auth()->forgetGuards();

    foreach (['/insurances', '/insurances/summary'] as $chemin) {
        $this->getJson(R::url($this->org, $chemin))->assertUnauthorized();
    }

    foreach (MemberRole::cases() as $role) {
        P::changerDeCompte($this, L::membre($this->org, $role));

        foreach (['/insurances', '/insurances/summary'] as $chemin) {
            $this->getJson(R::url($this->org, $chemin))->assertStatus($role === MemberRole::Accountant ? 403 : 200);
        }
    }

    P::changerDeCompte($this, L::titulaire($autre));
    $this->getJson(R::url($this->org, '/insurances'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    expect($this->getJson(R::url($autre, '/insurances'))->assertOk()->json('data'))->toBe([])
        ->and($this->getJson(R::url($autre, '/insurances/summary'))->json('data.total'))->toBe(0);
});

it('refuse un jeton opérateur et les paramètres hors liste blanche', function (): void {
    foreach (['?view=autre', '?sort=insurer', '?state=rejected', '?property=1', '?per_page=101', '?ends_from=demain'] as $requete) {
        $this->getJson(R::url($this->org, "/insurances{$requete}"))->assertUnprocessable();
    }

    $membre = L::membre($this->org, MemberRole::Owner);
    X::changer();
    $this->withToken(X::jetonOperateur($membre))->getJson(R::url($this->org, '/insurances'))
        ->assertForbidden()->assertJsonPath('code', 'operator_token_forbidden');
});
