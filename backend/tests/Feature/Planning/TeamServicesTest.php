<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Planning\Models\PlanningAssignment;
use App\Modules\Planning\Models\PlanningService;
use App\Shared\Audit\AuditLog;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->actingAs($this->titulaire);
});

function creerServiceApi(array $corps = []): array
{
    return test()->postJson(P::url(test()->org, '/services'), P::service($corps))->assertCreated()->json('data');
}

it('exige un jeton, la bonne organisation et, pour écrire, owner, admin ou manager', function (): void {
    $id = creerServiceApi()['id'];
    $lectures = [P::url($this->org, '/services'), P::url($this->org, "/services/{$id}")];
    $ecritures = [
        ['post', P::url($this->org, '/services'), P::service()],
        ['post', P::url($this->org, "/services/{$id}/publish"), []],
        ['post', P::url($this->org, "/services/{$id}/archive"), []],
        ['delete', P::url($this->org, "/services/{$id}"), []],
    ];

    auth()->forgetGuards();
    foreach ($lectures as $url) {
        $this->getJson($url)->assertUnauthorized();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    foreach ($lectures as $url) {
        $this->getJson($url)->assertOk();
    }
    foreach ($ecritures as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }

    C::changerDeCompte($this, C::titulaire(C::organisation()));
    foreach ([...$lectures, ...array_column($ecritures, 1)] as $url) {
        $this->json(str_contains($url, '/publish') || str_contains($url, '/archive') ? 'post' : 'get', $url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
});

it('crée un brouillon numéroté, avec la couleur du type et sans accepter les champs serveur', function (): void {
    $premier = creerServiceApi(['status' => 'published', 'number' => 99, 'created_by_user_id' => (string) fake()->uuid(), 'organization_id' => (string) fake()->uuid()]);
    $second = creerServiceApi(['name' => 'Service du soir', 'type' => 'evening', 'start_time' => '17:00', 'end_time' => '22:00']);

    expect($premier)->toMatchArray([
        'reference' => 'SRV-0001', 'name' => 'Service du matin', 'type' => 'morning', 'status' => 'draft', 'start_time' => '07:00', 'end_time' => '15:00',
        'color' => '#7FB8C7', 'is_recurring' => false, 'recurrence_days' => [], 'description' => null, 'assignments_count' => 0, 'published_at' => null,
    ])->and($premier['created_by'])->toBe(['user_id' => $this->titulaire->id, 'name' => $premier['created_by']['name'], 'active' => true])
        ->and($second['reference'])->toBe('SRV-0002')->and($second['color'])->toBe('#0B2E38');
    expect(C::dans($this->org, fn (): string => PlanningService::query()->findOrFail($premier['id'])->organization_id))->toBe($this->org->id);
});

it('garde couleur, jours de récurrence et description saisis', function (): void {
    $service = creerServiceApi(['type' => 'custom', 'color' => '#aabbcc', 'recurrence_days' => [7, 6], 'description' => ' Présence au bureau ']);

    expect($service)->toMatchArray(['color' => '#AABBCC', 'is_recurring' => true, 'recurrence_days' => [6, 7], 'description' => 'Présence au bureau']);
});

it('valide les champs en liste blanche et refuse le HTML', function (string $champ, mixed $valeur, string $erreur): void {
    $this->postJson(P::url($this->org, '/services'), P::service([$champ => $valeur]))->assertUnprocessable()->assertJsonValidationErrors([$erreur]);
})->with([
    'nom vide' => ['name', '', 'name'],
    'nom trop long' => ['name', str_repeat('a', 121), 'name'],
    'nom HTML' => ['name', '<b>x</b>', 'name'],
    'type inconnu' => ['type', 'sieste', 'type'],
    'heure de début invalide' => ['start_time', '25:00', 'start_time'],
    'heure de fin invalide' => ['end_time', '7h', 'end_time'],
    'fin égale au début' => ['end_time', '07:00', 'end_time'],
    'couleur invalide' => ['color', 'rouge', 'color'],
    'jour hors plage' => ['recurrence_days', [8], 'recurrence_days.0'],
    'jour en double' => ['recurrence_days', [1, 1], 'recurrence_days.0'],
    'description HTML' => ['description', '<script>1</script>', 'description'],
]);

it('accepte un service de nuit qui finit le lendemain', function (): void {
    creerServiceApi(['name' => 'Astreinte de nuit', 'type' => 'night', 'start_time' => '21:00', 'end_time' => '07:00']);
});

it('liste les services et filtre par statut, sans ceux d\'une autre organisation', function (): void {
    $brouillon = creerServiceApi();
    $publie = creerServiceApi(['name' => 'Service du soir']);
    $this->postJson(P::url($this->org, "/services/{$publie['id']}/publish"))->assertOk();
    P::creerService(C::organisation());

    $tous = $this->getJson(P::url($this->org, '/services'))->assertOk();
    expect(array_column($tous->json('data'), 'id'))->toBe([$brouillon['id'], $publie['id']])->and($tous->json('meta.has_more'))->toBeFalse();
    $pub = $this->getJson(P::url($this->org, '/services?status=published'))->assertOk()->json('data');
    expect(array_column($pub, 'id'))->toBe([$publie['id']])->and($pub[0]['status'])->toBe('published');
    $this->getJson(P::url($this->org, '/services?status=inconnu'))->assertUnprocessable();
});

it('pagine par curseur', function (): void {
    foreach (range(1, 3) as $n) {
        creerServiceApi(['name' => "Service {$n}"]);
    }
    $page = $this->getJson(P::url($this->org, '/services?per_page=2'))->assertOk();
    expect($page->json('data'))->toHaveCount(2)->and($page->json('meta.has_more'))->toBeTrue();
    $suite = $this->getJson(P::url($this->org, '/services?per_page=2&cursor='.$page->json('meta.next_cursor')))->assertOk();
    expect($suite->json('data'))->toHaveCount(1)->and($suite->json('data.0.name'))->toBe('Service 3');
    $this->getJson(P::url($this->org, '/services?cursor=nimportequoi'))->assertUnprocessable();
});

it('ne montre jamais le service d\'une autre organisation', function (): void {
    $etranger = P::creerService(C::organisation());
    $url = P::url($this->org, "/services/{$etranger->id}");

    $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'planning_service_not_found');
    $this->postJson("{$url}/publish")->assertNotFound()->assertJsonPath('code', 'planning_service_not_found');
    $this->postJson("{$url}/archive")->assertNotFound();
    $this->deleteJson($url)->assertNotFound()->assertJsonPath('code', 'planning_service_not_found');
    $this->getJson(P::url($this->org, '/services/pas-un-uuid'))->assertNotFound();
    expect(PlanningService::withoutGlobalScopes()->findOrFail($etranger->id)->status->value)->toBe('draft')->and(PlanningService::withoutGlobalScopes()->withTrashed()->findOrFail($etranger->id)->deleted_at)->toBeNull();
});

it('publie un brouillon une seule fois, puis archive un service publié', function (): void {
    $id = creerServiceApi()['id'];
    $url = P::url($this->org, "/services/{$id}");

    $this->postJson("{$url}/archive")->assertConflict()->assertJsonPath('code', 'planning_service_not_published');
    $this->postJson("{$url}/publish")->assertOk()->assertJsonPath('data.status', 'published');
    expect($this->getJson($url)->json('data.published_at'))->not->toBeNull();
    $this->postJson("{$url}/publish")->assertConflict()->assertJsonPath('code', 'planning_service_not_draft');
    $this->postJson("{$url}/archive")->assertOk()->assertJsonPath('data.status', 'archived');
    $this->postJson("{$url}/archive")->assertConflict();
    $this->postJson("{$url}/publish")->assertConflict()->assertJsonPath('code', 'planning_service_not_draft');
});

it('supprime un service et ses affectations sans effacer les lignes, en l\'auditant', function (): void {
    $service = creerServiceApi();
    $this->postJson(P::url($this->org, "/services/{$service['id']}/publish"))->assertOk();
    $affectation = $this->postJson(P::url($this->org, '/assignments'), ['service_id' => $service['id'], 'user_id' => $this->titulaire->id, 'on_date' => '2026-12-01'])->assertCreated()->json('data');
    expect($this->getJson(P::url($this->org, "/services/{$service['id']}"))->json('data.assignments_count'))->toBe(1);

    $this->deleteJson(P::url($this->org, "/services/{$service['id']}"))->assertNoContent();

    $this->getJson(P::url($this->org, "/services/{$service['id']}"))->assertNotFound()->assertJsonPath('code', 'planning_service_not_found');
    $this->getJson(P::url($this->org, "/assignments/{$affectation['id']}"))->assertNotFound()->assertJsonPath('code', 'planning_assignment_not_found');
    expect(C::dans($this->org, fn (): array => [PlanningService::onlyTrashed()->count(), PlanningAssignment::onlyTrashed()->count()]))->toBe([1, 1])
        ->and(AuditLog::query()->where('subject_id', $service['id'])->where('action', 'like', '%deleted%')->exists())->toBeTrue();
});
