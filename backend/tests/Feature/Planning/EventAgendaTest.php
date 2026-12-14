<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Parties\Models\Party;
use App\Modules\Planning\Models\PlanningEventAttendee;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->membre = C::membre($this->org, MemberRole::Manager);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $this->membre->id)->update(['first_name' => 'Marc', 'last_name' => 'Chevalier']));
    $this->site = C::site($this->org, ['name' => 'Résidence du Parc']);
    $this->lot = C::lot($this->org, $this->site, attributs: ['reference' => 'APT-6']);
    $this->bail = R::bailSigne($this->org, ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
    R::occuper($this->org, $this->bail, $this->lot, ['valid_from' => '2026-01-01']);
    R::lier($this->org, $this->bail, L::dans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Léa Vidal'])), ['valid_from' => '2026-01-01']);
    $this->plombier = L::dans($this->org, fn (): Party => Party::factory()->company('Plomberie Rhône')->create());
    $this->actingAs($this->titulaire);
});

/** @return list<string> */
function titresAgenda(string $requete = ''): array
{
    return array_column(test()->getJson(P::url(test()->org, "/events?from=2026-11-01&to=2027-01-01{$requete}"))->assertOk()->json('data'), 'title');
}

function participant(string $evenement, ?string $compte = null, ?string $fiche = null): void
{
    C::dans(test()->org, fn () => PlanningEventAttendee::query()->create(['event_id' => $evenement, 'user_id' => $compte, 'party_id' => $fiche]));
}

function agendaDeTest(): void
{
    $visite = P::creerEvenement(test()->org, ['title' => 'Visite de sortie', 'kind' => 'visit', 'starts_on' => '2026-12-01', 'lease_id' => test()->bail->id, 'unit_id' => test()->lot->id, 'property_id' => test()->site->id]);
    $fuite = P::creerEvenement(test()->org, ['title' => 'Réparation', 'starts_on' => '2026-12-02', 'created_by_user_id' => test()->titulaire->id]);
    participant($fuite->id, fiche: test()->plombier->id);
    participant($visite->id, compte: test()->membre->id);
    P::creerEvenement(test()->org, ['title' => 'Échéance assurance', 'kind' => 'deadline', 'starts_on' => '2026-12-03']);
}

it('nomme le bien, le lot, les participants et le locataire de chaque occurrence', function (): void {
    agendaDeTest();

    $occurrences = collect($this->getJson(P::url($this->org, '/events?from=2026-12-01&to=2026-12-10'))->assertOk()->json('data'))->keyBy('title');

    expect($occurrences['Visite de sortie'])->toMatchArray([
        'property' => ['id' => $this->site->id, 'name' => 'Résidence du Parc'],
        'unit' => ['id' => $this->lot->id, 'reference' => 'APT-6'],
        'attendees' => [['user_id' => $this->membre->id, 'party_id' => null, 'name' => 'Marc Chevalier']],
    ])->and($occurrences['Visite de sortie']['tenants'][0]['name'])->toBe('Léa Vidal')
        ->and($occurrences['Réparation']['attendees'])->toBe([['user_id' => null, 'party_id' => $this->plombier->id, 'name' => 'Plomberie Rhône']])
        ->and($occurrences['Échéance assurance']['property'])->toBeNull();
});

it('filtre l\'agenda par type, collaborateur et bien', function (): void {
    agendaDeTest();

    expect(titresAgenda('&kind=deadline'))->toBe(['Échéance assurance'])
        ->and(titresAgenda("&collaborator={$this->membre->id}"))->toBe(['Visite de sortie'])
        ->and(titresAgenda('&collaborator=me'))->toBe(['Réparation'])
        ->and(titresAgenda("&property={$this->site->id}"))->toBe(['Visite de sortie'])
        ->and(titresAgenda("&unit={$this->lot->id}"))->toBe(['Visite de sortie']);
});

it('cherche par titre, bien ou personne', function (): void {
    agendaDeTest();

    expect(titresAgenda('&q=assurance'))->toBe(['Échéance assurance'])
        ->and(titresAgenda('&q=vidal'))->toBe(['Visite de sortie'])
        ->and(titresAgenda('&q=rhone&search_in=person'))->toBe(['Réparation'])
        ->and(titresAgenda('&q=chevalier&search_in=person'))->toBe(['Visite de sortie'])
        ->and(titresAgenda('&q=parc&search_in=property'))->toBe(['Visite de sortie'])
        ->and(titresAgenda('&q=vidal&search_in=title'))->toBe([])
        ->and(titresAgenda('&q=introuvable'))->toBe([]);
});

it('refuse un filtre hors liste', function (string $requete, string $champ): void {
    $this->getJson(P::url($this->org, "/events?from=2026-12-01&to=2026-12-10&{$requete}"))->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([['kind=fete', 'kind'], ['collaborator=moi', 'collaborator'], ['search_in=notes', 'search_in'], ['unit=abc', 'unit']]);

it('reste fermé aux autres organisations et aux anonymes', function (): void {
    agendaDeTest();
    $autre = C::organisation();
    C::changerDeCompte($this, C::titulaire($autre));
    $this->getJson(P::url($autre, '/events?from=2026-11-01&to=2027-01-01&q=vidal'))->assertOk()->assertJsonPath('data', []);
    $this->getJson(P::url($this->org, '/events?from=2026-11-01&to=2027-01-01'))->assertNotFound();
    auth()->forgetGuards();
    $this->getJson(P::url($this->org, '/events?from=2026-11-01&to=2027-01-01'))->assertUnauthorized();
});

it('nomme les occurrences en un nombre de requêtes constant', function (string $requete): void {
    $mesurer = function () use ($requete): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        titresAgenda($requete);
        $total = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $total;
    };
    agendaDeTest();
    $mesurer();
    $avant = $mesurer();

    for ($i = 0; $i < 5; $i++) {
        $lot = C::lot($this->org, C::site($this->org));
        $evenement = P::creerEvenement($this->org, ['title' => 'Visite de plus', 'unit_id' => $lot->id, 'property_id' => $lot->property_id]);
        participant($evenement->id, fiche: L::partie($this->org)->id);
    }

    expect($mesurer())->toBe($avant);
})->with(['liste' => '', 'recherche' => '&q=vidal']);
