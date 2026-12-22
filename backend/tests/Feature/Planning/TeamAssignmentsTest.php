<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Enums\MemberStatus;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Planning\Models\PlanningAssignment;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->membre = C::membre($this->org, MemberRole::Manager);
    $this->actingAs($this->titulaire);
    $this->service = P::creerService($this->org, ['status' => 'published', 'name' => 'Service de l\'après-midi', 'type' => 'afternoon', 'start_time' => '13:00', 'end_time' => '21:00']);
});

function affecter(array $corps = []): array
{
    return test()->postJson(P::url(test()->org, '/assignments'), ['service_id' => test()->service->id, 'user_id' => test()->membre->id, 'on_date' => '2026-12-02', ...$corps])->assertCreated()->json('data');
}

it('exige un jeton, la bonne organisation et, pour écrire, owner, admin ou manager', function (): void {
    $id = affecter()['id'];
    $corps = ['service_id' => $this->service->id, 'user_id' => $this->membre->id, 'on_date' => '2026-12-03'];

    auth()->forgetGuards();
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2026-12-08'))->assertUnauthorized();
    $this->getJson(P::url($this->org, "/assignments/{$id}"))->assertUnauthorized();
    $this->postJson(P::url($this->org, '/assignments'), $corps)->assertUnauthorized();
    $this->deleteJson(P::url($this->org, "/assignments/{$id}"))->assertUnauthorized();

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2026-12-08'))->assertOk();
    $this->getJson(P::url($this->org, "/assignments/{$id}"))->assertOk();
    $this->postJson(P::url($this->org, '/assignments'), $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->deleteJson(P::url($this->org, "/assignments/{$id}"))->assertForbidden()->assertJsonPath('code', 'role_forbidden');

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2026-12-08'))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->postJson(P::url($this->org, '/assignments'), $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    $this->deleteJson(P::url($this->org, "/assignments/{$id}"))->assertNotFound()->assertJsonPath('code', 'organization_not_found');
});

it('crée une affectation et la rend avec son service et ses personnes', function (): void {
    $creee = affecter(['notes' => ' Accueil des visiteurs ', 'assigned_by_user_id' => (string) fake()->uuid()]);

    expect($creee)->toMatchArray(['on_date' => '2026-12-02', 'notes' => 'Accueil des visiteurs'])
        ->and($creee['collaborator'])->toMatchArray(['user_id' => $this->membre->id, 'active' => true])
        ->and($creee['assigned_by'])->toMatchArray(['user_id' => $this->titulaire->id, 'active' => true])
        ->and($creee['service'])->toMatchArray(['id' => $this->service->id, 'name' => 'Service de l\'après-midi', 'type' => 'afternoon', 'start_time' => '13:00', 'end_time' => '21:00', 'status' => 'published']);
    expect($this->getJson(P::url($this->org, "/assignments/{$creee['id']}"))->assertOk()->json('data'))->toBe($creee);
});

it('refuse un service brouillon ou archivé, inconnu ou d\'une autre organisation', function (): void {
    foreach (['draft', 'archived'] as $statut) {
        $service = P::creerService($this->org, ['status' => $statut]);
        $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $service->id, 'user_id' => $this->membre->id, 'on_date' => '2026-12-02'])->assertConflict()->assertJsonPath('code', 'planning_service_not_published');
    }
    foreach ([(string) fake()->uuid(), P::creerService(C::organisation(), ['status' => 'published'])->id] as $id) {
        $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $id, 'user_id' => $this->membre->id, 'on_date' => '2026-12-02'])->assertNotFound()->assertJsonPath('code', 'planning_service_not_found');
    }
    expect(C::dans($this->org, fn (): int => PlanningAssignment::query()->count()))->toBe(0);
});

it('refuse un collaborateur qui n\'est pas un membre actif', function (): void {
    $ancien = C::membre($this->org, MemberRole::Manager);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $ancien->id)->update(['status' => MemberStatus::Disabled]));
    $etranger = C::membre(C::organisation(), MemberRole::Manager);

    foreach ([$ancien->id, $etranger->id, (string) fake()->uuid()] as $id) {
        $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $this->service->id, 'user_id' => $id, 'on_date' => '2026-12-02'])->assertUnprocessable()->assertJsonPath('code', 'planning_assignee_invalid');
    }
});

it('refuse un doublon, mais accepte un autre jour ou un autre collaborateur', function (): void {
    affecter();
    $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $this->service->id, 'user_id' => $this->membre->id, 'on_date' => '2026-12-02'])->assertConflict()->assertJsonPath('code', 'planning_assignment_duplicate');
    affecter(['on_date' => '2026-12-03']);
    affecter(['user_id' => $this->titulaire->id]);
});

it('refuse un collaborateur en indisponibilité approuvée, pas en attente', function (): void {
    P::creerIndisponibilite($this->org, ['user_id' => $this->membre->id, 'start_on' => '2026-12-02', 'end_on' => '2026-12-04']);
    affecter();
    P::creerIndisponibilite($this->org, ['user_id' => $this->titulaire->id, 'start_on' => '2026-12-02', 'end_on' => '2026-12-04', 'approved_at' => now(), 'approved_by_user_id' => $this->membre->id]);

    $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $this->service->id, 'user_id' => $this->titulaire->id, 'on_date' => '2026-12-04'])->assertConflict()->assertJsonPath('code', 'planning_collaborator_unavailable');
    affecter(['user_id' => $this->titulaire->id, 'on_date' => '2026-12-05']);
});

it('valide les champs en liste blanche', function (string $champ, mixed $valeur): void {
    $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $this->service->id, 'user_id' => $this->membre->id, 'on_date' => '2026-12-02', $champ => $valeur])->assertUnprocessable()->assertJsonValidationErrors([$champ]);
})->with([
    'service non UUID' => ['service_id', 'abc'],
    'collaborateur non UUID' => ['user_id', 'abc'],
    'date invalide' => ['on_date', '02/12/2026'],
    'date impossible' => ['on_date', '2026-02-30'],
    'notes trop longues' => ['notes', str_repeat('a', 501)],
    'notes HTML' => ['notes', '<b>x</b>'],
]);

it('liste les affectations d\'une période triées, avec filtres collaborateur et service', function (): void {
    $soir = P::creerService($this->org, ['status' => 'published', 'name' => 'Soir', 'start_time' => '17:00', 'end_time' => '22:00']);
    $apres = affecter(['on_date' => '2026-12-03']);
    $matin = affecter(['on_date' => '2026-12-02']);
    $tard = $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $soir->id, 'user_id' => $this->titulaire->id, 'on_date' => '2026-12-03'])->assertCreated()->json('data');
    affecter(['on_date' => '2026-12-08']);

    $liste = $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2026-12-08'))->assertOk()->json('data');
    expect(array_column($liste, 'id'))->toBe([$matin['id'], $apres['id'], $tard['id']]);

    $siens = $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2026-12-08&collaborator=me'))->assertOk()->json('data');
    expect(array_column($siens, 'id'))->toBe([$tard['id']]);
    $duService = $this->getJson(P::url($this->org, "/assignments?from=2026-12-01&to=2026-12-08&service={$soir->id}"))->assertOk()->json('data');
    expect(array_column($duService, 'id'))->toBe([$tard['id']]);
});

it('borne la période à 62 jours et refuse les dates incohérentes', function (): void {
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2027-02-02'))->assertUnprocessable()->assertJsonPath('code', 'planning_range_too_wide');
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-01&to=2027-01-31'))->assertOk();
    $this->getJson(P::url($this->org, '/assignments?from=2026-12-08&to=2026-12-01'))->assertUnprocessable()->assertJsonValidationErrors(['to']);
    $this->getJson(P::url($this->org, '/assignments'))->assertUnprocessable()->assertJsonValidationErrors(['from', 'to']);
});

it('supprime une affectation sans effacer la ligne, jamais celle d\'une autre organisation', function (): void {
    $id = affecter()['id'];
    $autre = C::organisation();
    $etrangere = P::creerAffectation($autre, P::creerService($autre, ['status' => 'published']));

    $this->deleteJson(P::url($this->org, "/assignments/{$etrangere->id}"))->assertNotFound()->assertJsonPath('code', 'planning_assignment_not_found');
    $this->getJson(P::url($this->org, "/assignments/{$etrangere->id}"))->assertNotFound()->assertJsonPath('code', 'planning_assignment_not_found');
    $this->deleteJson(P::url($this->org, "/assignments/{$id}"))->assertNoContent();
    $this->getJson(P::url($this->org, "/assignments/{$id}"))->assertNotFound();
    expect(C::dans($this->org, fn (): int => PlanningAssignment::onlyTrashed()->count()))->toBe(1)
        ->and(C::dans($autre, fn (): int => PlanningAssignment::query()->count()))->toBe(1);
    affecter();
});
