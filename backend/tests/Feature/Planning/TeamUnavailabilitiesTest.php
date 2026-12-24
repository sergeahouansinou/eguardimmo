<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Planning\Models\PlanningUnavailability;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->membre = C::membre($this->org, MemberRole::Manager);
    $this->actingAs($this->titulaire);
});

function declarer(array $corps = []): array
{
    return test()->postJson(P::url(test()->org, '/unavailabilities'), ['user_id' => test()->membre->id, 'type' => 'leave', 'start_on' => '2026-12-01', 'end_on' => '2026-12-05', ...$corps])->assertCreated()->json('data');
}

it('exige un jeton, la bonne organisation et, pour écrire, owner, admin ou manager', function (): void {
    $id = declarer()['id'];
    $corps = ['user_id' => $this->membre->id, 'type' => 'sick', 'start_on' => '2026-12-10', 'end_on' => '2026-12-11'];
    $ecritures = [
        ['post', P::url($this->org, '/unavailabilities'), $corps],
        ['post', P::url($this->org, "/unavailabilities/{$id}/approve"), []],
        ['delete', P::url($this->org, "/unavailabilities/{$id}"), []],
    ];

    auth()->forgetGuards();
    $this->getJson(P::url($this->org, '/unavailabilities'))->assertUnauthorized();
    $this->getJson(P::url($this->org, "/unavailabilities/{$id}"))->assertUnauthorized();
    foreach ($ecritures as [$methode, $url, $donnees]) {
        $this->json($methode, $url, $donnees)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson(P::url($this->org, '/unavailabilities'))->assertOk();
    $this->getJson(P::url($this->org, "/unavailabilities/{$id}"))->assertOk();
    foreach ($ecritures as [$methode, $url, $donnees]) {
        $this->json($methode, $url, $donnees)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->getJson(P::url($this->org, '/unavailabilities'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    foreach ($ecritures as [$methode, $url, $donnees]) {
        $this->json($methode, $url, $donnees)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
});

it('déclare une indisponibilité en attente, sans accepter l\'approbation du client', function (): void {
    $creee = declarer(['reason' => ' Congé familial ', 'approved_at' => '2026-12-01T00:00:00Z', 'approved_by_user_id' => $this->titulaire->id, 'created_by_user_id' => (string) fake()->uuid()]);

    expect($creee)->toMatchArray(['type' => 'leave', 'start_on' => '2026-12-01', 'end_on' => '2026-12-05', 'days' => 5, 'reason' => 'Congé familial', 'is_approved' => false, 'approved_by' => null, 'approved_at' => null])
        ->and($creee['collaborator'])->toMatchArray(['user_id' => $this->membre->id, 'active' => true])
        ->and($creee['created_by']['user_id'])->toBe($this->titulaire->id);
    expect($this->getJson(P::url($this->org, "/unavailabilities/{$creee['id']}"))->assertOk()->json('data'))->toBe($creee);
    expect(declarer(['start_on' => '2026-12-07', 'end_on' => '2026-12-07'])['days'])->toBe(1);
});

it('valide les champs en liste blanche', function (string $champ, mixed $valeur): void {
    $this->postJson(P::url($this->org, '/unavailabilities'), ['user_id' => $this->membre->id, 'type' => 'leave', 'start_on' => '2026-12-01', 'end_on' => '2026-12-05', $champ => $valeur])->assertUnprocessable()->assertJsonValidationErrors([$champ]);
})->with([
    'collaborateur non UUID' => ['user_id', 'abc'],
    'type inconnu' => ['type', 'vacances'],
    'début invalide' => ['start_on', '01/12/2026'],
    'fin avant le début' => ['end_on', '2026-11-30'],
    'fin plus de 366 jours après' => ['end_on', '2027-12-02'],
    'motif trop long' => ['reason', str_repeat('a', 501)],
    'motif HTML' => ['reason', '<i>x</i>'],
]);

it('accepte une période d\'un an exactement', function (): void {
    declarer(['end_on' => '2027-11-30']);
});

it('refuse un collaborateur qui n\'est pas un membre actif', function (): void {
    $etranger = C::membre(C::organisation(), MemberRole::Manager);

    foreach ([$etranger->id, (string) fake()->uuid()] as $id) {
        $this->postJson(P::url($this->org, '/unavailabilities'), ['user_id' => $id, 'type' => 'leave', 'start_on' => '2026-12-01', 'end_on' => '2026-12-05'])->assertUnprocessable()->assertJsonPath('code', 'planning_assignee_invalid');
    }
});

it('approuve une seule fois et fige l\'indisponibilité', function (): void {
    $id = declarer()['id'];
    $url = P::url($this->org, "/unavailabilities/{$id}");

    $approuvee = $this->postJson("{$url}/approve")->assertOk()->json('data');
    expect($approuvee)->toMatchArray(['is_approved' => true])->and($approuvee['approved_by']['user_id'])->toBe($this->titulaire->id)->and($approuvee['approved_at'])->not->toBeNull();
    $this->postJson("{$url}/approve")->assertConflict()->assertJsonPath('code', 'planning_unavailability_approved');
    $this->deleteJson($url)->assertConflict()->assertJsonPath('code', 'planning_unavailability_locked');
    expect(C::dans($this->org, fn (): int => PlanningUnavailability::query()->count()))->toBe(1);
});

it('supprime une indisponibilité en attente sans effacer la ligne', function (): void {
    $id = declarer()['id'];

    $this->deleteJson(P::url($this->org, "/unavailabilities/{$id}"))->assertNoContent();
    $this->getJson(P::url($this->org, "/unavailabilities/{$id}"))->assertNotFound()->assertJsonPath('code', 'planning_unavailability_not_found');
    expect(C::dans($this->org, fn (): int => PlanningUnavailability::onlyTrashed()->count()))->toBe(1);
});

it('ne laisse jamais lire, approuver ni supprimer celle d\'une autre organisation', function (): void {
    $etrangere = P::creerIndisponibilite(C::organisation());
    $url = P::url($this->org, "/unavailabilities/{$etrangere->id}");

    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'planning_unavailability_not_found');
    $this->postJson("{$url}/approve")->assertNotFound()->assertJsonPath('code', 'planning_unavailability_not_found');
    $this->deleteJson($url)->assertNotFound()->assertJsonPath('code', 'planning_unavailability_not_found');
    expect($this->getJson(P::url($this->org, '/unavailabilities'))->json('data'))->toBe([]);
    expect(PlanningUnavailability::withoutGlobalScopes()->findOrFail($etrangere->id)->approved_at)->toBeNull();
});

it('liste par début décroissant, filtre par approbation, collaborateur et période', function (): void {
    $ancienne = declarer(['start_on' => '2026-11-12', 'end_on' => '2026-11-13']);
    $recente = declarer(['start_on' => '2026-12-21', 'end_on' => '2026-12-25', 'user_id' => $this->titulaire->id]);
    $milieu = declarer(['start_on' => '2026-12-01', 'end_on' => '2026-12-03']);
    $this->postJson(P::url($this->org, "/unavailabilities/{$milieu['id']}/approve"))->assertOk();

    $ids = fn (string $requete): array => array_column($this->getJson(P::url($this->org, "/unavailabilities{$requete}"))->assertOk()->json('data'), 'id');
    expect($ids(''))->toBe([$recente['id'], $milieu['id'], $ancienne['id']])
        ->and($ids('?approval=pending'))->toBe([$recente['id'], $ancienne['id']])
        ->and($ids('?approval=approved'))->toBe([$milieu['id']])
        ->and($ids('?collaborator=me'))->toBe([$recente['id']])
        ->and($ids('?from=2026-12-02&to=2026-12-22'))->toBe([$recente['id'], $milieu['id']])
        ->and($ids('?from=2026-12-04&to=2026-12-21'))->toBe([]);
    $this->getJson(P::url($this->org, '/unavailabilities?approval=autre'))->assertUnprocessable();
    $this->getJson(P::url($this->org, '/unavailabilities?cursor=xx'))->assertUnprocessable();
});

it('pagine par curseur', function (): void {
    foreach (['2026-12-01', '2026-12-02', '2026-12-03'] as $jour) {
        declarer(['start_on' => $jour, 'end_on' => $jour]);
    }
    $page = $this->getJson(P::url($this->org, '/unavailabilities?per_page=2'))->assertOk();
    expect($page->json('data'))->toHaveCount(2)->and($page->json('meta.has_more'))->toBeTrue();
    $suite = $this->getJson(P::url($this->org, '/unavailabilities?per_page=2&cursor='.$page->json('meta.next_cursor')))->assertOk();
    expect($suite->json('data'))->toHaveCount(1)->and($suite->json('data.0.start_on'))->toBe('2026-12-01');
});

it('compte services, affectations et indisponibilités', function (): void {
    $publie = P::creerService($this->org, ['status' => 'published']);
    P::creerService($this->org);
    P::creerService($this->org, ['status' => 'archived']);
    P::creerAffectation($this->org, $publie, ['on_date' => '2026-12-02']);
    P::creerAffectation($this->org, $publie, ['on_date' => '2026-12-09']);
    declarer();
    $approuvee = declarer(['start_on' => '2026-12-10', 'end_on' => '2026-12-10']);
    $this->postJson(P::url($this->org, "/unavailabilities/{$approuvee['id']}/approve"))->assertOk();
    P::creerService(C::organisation());

    $this->getJson(P::url($this->org, '/team/stats?from=2026-12-01&to=2026-12-08'))->assertOk()->assertExactJson(['data' => [
        'services' => ['total' => 3, 'published' => 1, 'draft' => 1, 'archived' => 1],
        'assignments' => ['total' => 2, 'in_range' => 1, 'collaborators_active' => 2],
        'unavailabilities' => ['total' => 2, 'pending' => 1],
    ]]);
    $this->getJson(P::url($this->org, '/team/stats'))->assertUnprocessable();

    auth()->forgetGuards();
    $this->getJson(P::url($this->org, '/team/stats?from=2026-12-01&to=2026-12-08'))->assertUnauthorized();
});
