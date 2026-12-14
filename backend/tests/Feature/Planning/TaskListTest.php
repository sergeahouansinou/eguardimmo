<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Parties\Models\Party;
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
    $this->site = C::site($this->org, ['name' => 'Résidence du Parc']);
    $this->lot = C::lot($this->org, $this->site, attributs: ['reference' => 'APT-7']);
    $this->bail = R::bailSigne($this->org, ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
    R::occuper($this->org, $this->bail, $this->lot, ['valid_from' => '2026-01-01']);
    $this->locataire = L::dans($this->org, fn (): Party => Party::factory()->create(['display_name' => 'Louis Petit']));
    R::lier($this->org, $this->bail, $this->locataire, ['valid_from' => '2026-01-01']);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $this->membre->id)->update(['first_name' => 'Marc', 'last_name' => 'Chevalier']));
    $this->actingAs($this->titulaire);
});

/** @return list<string> */
function titresDeTaches(string $requete): array
{
    return array_column(test()->getJson(P::url(test()->org, "/tasks{$requete}"))->assertOk()->json('data'), 'title');
}

function jeuDeTaches(): void
{
    P::creerTache(test()->org, ['title' => 'Appeler le plombier', 'due_on' => '2026-11-10', 'assignee_user_id' => test()->titulaire->id, 'priority' => 'urgent']);
    P::creerTache(test()->org, ['title' => 'Relancer le loyer', 'due_on' => '2026-11-25', 'lease_id' => test()->bail->id, 'unit_id' => test()->lot->id, 'property_id' => test()->site->id]);
    P::creerTache(test()->org, ['title' => 'Visite annuelle', 'due_on' => '2026-11-26', 'property_id' => test()->site->id, 'assignee_user_id' => test()->membre->id, 'priority' => 'low']);
    P::creerTache(test()->org, ['title' => 'Classer le dossier', 'due_on' => '2026-11-12', 'status' => 'done', 'done_at' => '2026-11-12 10:00:00', 'assignee_user_id' => test()->titulaire->id]);
    P::creerTache(test()->org, ['title' => 'Abandonnée', 'due_on' => '2026-11-01', 'status' => 'cancelled']);
}

it('sert les compteurs d\'onglet et filtre par onglet, hors annulées', function (): void {
    jeuDeTaches();

    $this->getJson(P::url($this->org, '/tasks?per_page=1'))->assertOk()
        ->assertJsonPath('meta.tabs', ['mine' => 2, 'team' => 4, 'overdue' => 1, 'done' => 1, 'open' => 3])
        ->assertJsonCount(1, 'data');

    expect(titresDeTaches('?tab=team'))->toBe(['Appeler le plombier', 'Classer le dossier', 'Relancer le loyer', 'Visite annuelle'])
        ->and(titresDeTaches('?tab=mine'))->toBe(['Appeler le plombier', 'Classer le dossier'])
        ->and(titresDeTaches('?tab=overdue'))->toBe(['Appeler le plombier'])
        ->and(titresDeTaches('?tab=done'))->toBe(['Classer le dossier']);
});

it('filtre par priorité, et les compteurs suivent les filtres mais pas l\'onglet', function (): void {
    jeuDeTaches();

    expect(titresDeTaches('?priority=urgent'))->toBe(['Appeler le plombier'])
        ->and(titresDeTaches('?priority=low&tab=team'))->toBe(['Visite annuelle']);

    $this->getJson(P::url($this->org, '/tasks?priority=low&tab=done'))->assertOk()
        ->assertJsonPath('data', [])
        ->assertJsonPath('meta.tabs', ['mine' => 0, 'team' => 1, 'overdue' => 0, 'done' => 0, 'open' => 1]);
});

it('cherche dans le titre, le bien ou le locataire selon `search_in`', function (): void {
    jeuDeTaches();

    expect(titresDeTaches('?q=plombier'))->toBe(['Appeler le plombier'])
        ->and(titresDeTaches('?q=petit'))->toBe(['Relancer le loyer'])
        ->and(titresDeTaches('?q=residence'))->toBe(['Relancer le loyer', 'Visite annuelle'])
        ->and(titresDeTaches('?q=apt-7&search_in=property'))->toBe(['Relancer le loyer'])
        ->and(titresDeTaches('?q=petit&search_in=title'))->toBe([])
        ->and(titresDeTaches('?q=plombier&search_in=tenant'))->toBe([])
        ->and(titresDeTaches('?q=introuvable'))->toBe([])
        ->and(titresDeTaches('?q=%25'))->toBe([]);
});

it('pagine par numéro de page avec le total, sans casser la pagination par curseur', function (): void {
    jeuDeTaches();

    $this->getJson(P::url($this->org, '/tasks?page=2&per_page=3'))->assertOk()
        ->assertJsonPath('meta.page', 2)->assertJsonPath('meta.per_page', 3)->assertJsonPath('meta.total', 4)->assertJsonPath('meta.last_page', 2)
        ->assertJsonPath('meta.has_more', false)->assertJsonCount(1, 'data');

    $premiere = $this->getJson(P::url($this->org, '/tasks?per_page=3'))->assertOk()->assertJsonPath('meta.has_more', true)->assertJsonMissingPath('meta.total');
    $this->getJson(P::url($this->org, '/tasks?per_page=3&cursor='.$premiere->json('meta.next_cursor')))->assertOk()->assertJsonCount(1, 'data');

    $this->getJson(P::url($this->org, '/tasks?page=1&cursor='.$premiere->json('meta.next_cursor')))->assertUnprocessable()->assertJsonValidationErrors('page');
});

it('nomme le responsable, le bien, le lot et le locataire de chaque tâche', function (): void {
    jeuDeTaches();

    $taches = collect($this->getJson(P::url($this->org, '/tasks'))->assertOk()->json('data'))->keyBy('title');

    expect($taches['Relancer le loyer'])->toMatchArray([
        'priority' => 'normal', 'assignee' => null, 'property' => ['id' => $this->site->id, 'name' => 'Résidence du Parc'],
        'unit' => ['id' => $this->lot->id, 'reference' => 'APT-7'], 'tenants' => [['id' => $this->locataire->id, 'name' => 'Louis Petit']],
    ])->and($taches['Visite annuelle']['unit'])->toBeNull()
        ->and($taches['Visite annuelle']['property']['name'])->toBe('Résidence du Parc')
        ->and($taches['Visite annuelle']['assignee']['user_id'])->toBe($this->membre->id)
        ->and($taches['Visite annuelle']['assignee']['name'])->toBe('Marc Chevalier');
});

it('enregistre la priorité à la création et à la modification, et refuse une valeur inconnue', function (): void {
    $tache = $this->postJson(P::url($this->org, '/tasks'), P::tache(['priority' => 'urgent']))->assertCreated()->assertJsonPath('data.priority', 'urgent')->json('data');
    $this->postJson(P::url($this->org, '/tasks'), P::tache())->assertCreated()->assertJsonPath('data.priority', 'normal');
    $this->patchJson(P::url($this->org, "/tasks/{$tache['id']}"), ['lock_version' => 1, 'priority' => 'low'])->assertOk()->assertJsonPath('data.priority', 'low');
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['priority' => 'haute']))->assertUnprocessable()->assertJsonValidationErrors('priority');
    $this->patchJson(P::url($this->org, "/tasks/{$tache['id']}"), ['lock_version' => 2, 'priority' => null])->assertUnprocessable()->assertJsonValidationErrors('priority');

    $cle = (string) fake()->uuid();
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['client_id' => $cle, 'priority' => 'urgent']))->assertCreated();
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['client_id' => $cle, 'priority' => 'urgent']))->assertOk();
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['client_id' => $cle]))->assertStatus(409);
});

it('refuse un onglet, une cible de recherche ou une page hors liste', function (string $requete, string $champ): void {
    $this->getJson(P::url($this->org, "/tasks?{$requete}"))->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    ['tab=toutes', 'tab'],
    ['search_in=notes', 'search_in'],
    ['priority=haute', 'priority'],
    ['page=0', 'page'],
    ['q='.str_repeat('a', 101), 'q'],
]);

it('n\'expose ni les tâches ni les noms d\'une autre organisation', function (): void {
    jeuDeTaches();
    $autre = C::organisation();
    P::creerTache($autre, ['title' => 'Secret du voisin']);

    $this->getJson(P::url($this->org, '/tasks?q=secret'))->assertOk()->assertJsonPath('data', [])->assertJsonPath('meta.tabs.team', 0);
    C::changerDeCompte($this, C::titulaire($autre));
    $this->getJson(P::url($autre, '/tasks?q=petit'))->assertOk()->assertJsonPath('data', []);
    $this->getJson(P::url($this->org, '/tasks'))->assertNotFound();
});

it('lit la liste enrichie et la recherche en un nombre de requêtes constant', function (string $requete): void {
    $mesurer = function () use ($requete): int {
        DB::flushQueryLog();
        DB::enableQueryLog();
        $this->getJson(P::url($this->org, "/tasks{$requete}"))->assertOk();
        $total = count(DB::getQueryLog());
        DB::disableQueryLog();

        return $total;
    };
    jeuDeTaches();
    $mesurer();
    $avant = $mesurer();

    for ($i = 0; $i < 6; $i++) {
        $lot = C::lot($this->org, C::site($this->org));
        $bail = R::bailSigne($this->org, ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
        R::occuper($this->org, $bail, $lot, ['valid_from' => '2026-01-01']);
        R::lier($this->org, $bail, L::partie($this->org), ['valid_from' => '2026-01-01']);
        P::creerTache($this->org, ['lease_id' => $bail->id, 'unit_id' => $lot->id, 'property_id' => $lot->property_id, 'assignee_user_id' => $this->membre->id]);
    }

    expect($mesurer())->toBe($avant);
})->with(['liste' => '', 'page numérotée' => '?page=1', 'recherche' => '?q=petit']);
