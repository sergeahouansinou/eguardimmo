<?php

declare(strict_types=1);

use App\Modules\Incidents\Models\IncidentTask;
use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org);
    $this->lot = C::lot($this->org, $this->site);
    $this->bail = R::bailSigne($this->org, ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
    R::occuper($this->org, $this->bail, $this->lot, ['valid_from' => '2026-01-01', 'is_main' => true]);
    $this->actingAs($this->titulaire);
    $this->incident = $this->postJson(I::url($this->org), I::incident($this->lot->id, ['priority' => 'high']))->assertCreated()->json('data');
    $this->url = I::url($this->org, "/{$this->incident['id']}/tasks");
});

function liensDesIncidents(string $incidentId): int
{
    return C::dans(test()->org, fn (): int => IncidentTask::query()->where('incident_id', $incidentId)->count());
}

it('crée une tâche corrective visible dans Planning, liée au lot, au bien et au bail de l\'incident', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);

    $reponse = $this->postJson($this->url, ['title' => 'Réparer la fuite', 'due_on' => '2026-12-05', 'assignee_user_id' => $membre->id, 'remind_days_before' => 2])->assertCreated()
        ->assertJsonPath('data.title', 'Réparer la fuite')
        ->assertJsonPath('data.status', 'open')
        ->assertJsonPath('data.due_on', '2026-12-05')
        ->assertJsonPath('data.done_on', null)
        ->assertJsonPath('data.assignee.id', $membre->id)
        ->assertJsonPath('data.assignee.name', 'Marc Chevalier');
    $id = $reponse->json('data.id');

    $this->getJson(P::url($this->org, "/tasks/{$id}"))->assertOk()
        ->assertJsonPath('data.unit_id', $this->lot->id)
        ->assertJsonPath('data.property_id', $this->site->id)
        ->assertJsonPath('data.lease_id', $this->bail->id)
        ->assertJsonPath('data.priority', 'urgent')
        ->assertJsonPath('data.remind_days_before', 2)
        ->assertJsonPath('data.created_by_user_id', $this->titulaire->id);
    expect(liensDesIncidents($this->incident['id']))->toBe(1)
        ->and(C::dans($this->org, fn (): bool => IncidentTask::query()->where('incident_id', $this->incident['id'])->where('task_id', $id)->exists()))->toBeTrue();
});

it('affiche les tâches liées au détail et dans le compteur, avec leur avancement dans Planning', function (): void {
    $premiere = $this->postJson($this->url, ['title' => 'Appeler le plombier', 'due_on' => '2026-12-05'])->assertCreated()->json('data.id');
    $this->travelTo(CarbonImmutable::parse('2026-11-21 23:30:00', 'UTC'));
    $deuxieme = $this->postJson($this->url, ['title' => 'Contrôler la réparation', 'due_on' => '2026-12-10'])->assertCreated()->json('data.id');
    $this->postJson(P::url($this->org, "/tasks/{$premiere}/complete"))->assertOk();

    $detail = $this->getJson(I::url($this->org, "/{$this->incident['id']}"))->assertOk()
        ->assertJsonPath('data.task_count', 2)
        ->assertJsonPath('data.tasks.0.id', $premiere)
        ->assertJsonPath('data.tasks.0.status', 'done')
        ->assertJsonPath('data.tasks.0.done_on', '2026-11-22')
        ->assertJsonPath('data.tasks.1.id', $deuxieme)
        ->assertJsonPath('data.tasks.1.status', 'open')
        ->assertJsonPath('data.tasks.1.done_on', null)
        ->assertJsonPath('data.tasks.1.assignee', null)
        ->assertJsonPath('data.address.line1', fn ($v) => is_string($v))
        ->assertJsonPath('data.unit.id', $this->lot->id)
        ->assertJsonPath('data.reporter.name', 'Awa Diallo');
    expect($detail->json('data.address'))->toHaveKeys(['line1', 'line2', 'postal_code', 'city', 'country']);

    $this->getJson(I::url($this->org))->assertOk()->assertJsonPath('data.0.task_count', 2)->assertJsonMissingPath('data.0.tasks')->assertJsonMissingPath('data.0.address');
});

it('rend 0 tâche et une liste vide pour un incident sans tâche', function (): void {
    $this->getJson(I::url($this->org, "/{$this->incident['id']}"))->assertOk()->assertJsonPath('data.task_count', 0)->assertJsonPath('data.tasks', []);
});

it('rejoue une création par client_id sans doubler la tâche ni le lien', function (): void {
    $corps = ['title' => 'Réparer', 'due_on' => '2026-12-05', 'client_id' => (string) Str::uuid7()];

    $id = $this->postJson($this->url, $corps)->assertCreated()->json('data.id');
    $this->postJson($this->url, $corps)->assertOk()->assertJsonPath('data.id', $id);
    $this->postJson($this->url, [...$corps, 'title' => 'Autre titre'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');

    expect(liensDesIncidents($this->incident['id']))->toBe(1);
});

it('refuse un client_id déjà pris par une tâche non liée à cet incident', function (): void {
    $client = (string) Str::uuid7();
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['title' => 'Réparer', 'due_on' => '2026-12-05', 'unit_id' => $this->lot->id, 'client_id' => $client]))->assertCreated();

    $this->postJson($this->url, ['title' => 'Réparer', 'due_on' => '2026-12-05', 'client_id' => $client])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');

    expect(liensDesIncidents($this->incident['id']))->toBe(0);
});

it('refuse un responsable qui n\'est pas membre actif, sans créer ni tâche ni lien', function (): void {
    $this->postJson($this->url, ['title' => 'Réparer', 'due_on' => '2026-12-05', 'assignee_user_id' => (string) Str::uuid7()])->assertUnprocessable()->assertJsonPath('code', 'planning_assignee_invalid');

    expect(liensDesIncidents($this->incident['id']))->toBe(0);
    $this->getJson(P::url($this->org, '/tasks'))->assertOk()->assertJsonCount(0, 'data');
});

it('valide le corps : titre, échéance, responsable, rappel, client', function (array $changement, string $champ): void {
    $this->postJson($this->url, [...['title' => 'Réparer', 'due_on' => '2026-12-05'], ...$changement])->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'titre absent' => [['title' => null], 'title'],
    'titre trop long' => [['title' => str_repeat('t', 121)], 'title'],
    'titre avec balise' => [['title' => '<b>Réparer</b>'], 'title'],
    'échéance absente' => [['due_on' => null], 'due_on'],
    'échéance mal formée' => [['due_on' => '05/12/2026'], 'due_on'],
    'responsable non uuid' => [['assignee_user_id' => 'x'], 'assignee_user_id'],
    'rappel négatif' => [['remind_days_before' => -1], 'remind_days_before'],
    'rappel trop grand' => [['remind_days_before' => 91], 'remind_days_before'],
    'client non uuid' => [['client_id' => 'x'], 'client_id'],
]);

it('ignore les liens et l\'état fournis par le client : la tâche suit toujours l\'incident', function (): void {
    $autreLot = C::lot($this->org, C::site($this->org));

    $id = $this->postJson($this->url, ['title' => 'Réparer', 'due_on' => '2026-12-05', 'unit_id' => $autreLot->id, 'property_id' => (string) Str::uuid7(), 'lease_id' => (string) Str::uuid7(), 'status' => 'done', 'priority' => 'low', 'created_by_user_id' => (string) Str::uuid7()])->assertCreated()->json('data.id');

    $this->getJson(P::url($this->org, "/tasks/{$id}"))->assertOk()
        ->assertJsonPath('data.unit_id', $this->lot->id)
        ->assertJsonPath('data.lease_id', $this->bail->id)
        ->assertJsonPath('data.status', 'open')
        ->assertJsonPath('data.priority', 'urgent')
        ->assertJsonPath('data.created_by_user_id', $this->titulaire->id);
});
