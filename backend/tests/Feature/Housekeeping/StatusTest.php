<?php

declare(strict_types=1);

use App\Modules\Housekeeping\Models\RoomState;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\OrganizationMember;
use Carbon\CarbonImmutable;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Housekeeping\HousekeepingContext as H;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 08:30:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org, ['name' => 'Résidence du Parc']);
    $this->lot = C::lot($this->org, $this->site, attributs: ['reference' => 'Chambre 2']);
    $this->actingAs($this->titulaire);
});

function creerTacheAvecLot(array $corps = []): array
{
    return test()->postJson(H::url(test()->org, '/tasks'), H::corps(test()->site->id, ['unit_id' => test()->lot->id, 'items' => ['Aérer', 'Laver les sols'], ...$corps]))->assertCreated()->json('data');
}

function etatDuLot(): ?RoomState
{
    return C::dans(test()->org, fn (): ?RoomState => RoomState::query()->where('unit_id', test()->lot->id)->first());
}

function agir(string $id, string $action): TestResponse
{
    return test()->postJson(H::url(test()->org, "/tasks/{$id}/{$action}"));
}

it('déroule le cycle : démarrer, cocher, terminer, valider l\'inspection', function (): void {
    $tache = creerTacheAvecLot();
    $id = $tache['id'];
    $premier = $tache['items'][0]['id'];

    agir($id, 'start')->assertOk()->assertJsonPath('data.status', 'in_progress')->assertJsonPath('data.started_at', '2026-12-22T08:30:00+00:00')->assertJsonPath('data.duration_minutes', null);
    $this->patchJson(H::url($this->org, "/tasks/{$id}/items/{$premier}"), ['done' => true])->assertOk()->assertJsonPath('data.checklist', ['done' => 1, 'total' => 2]);
    expect(etatDuLot())->toBeNull();

    $this->travelTo(CarbonImmutable::parse('2026-12-22 10:05:00', 'UTC'));
    agir($id, 'complete')->assertOk()
        ->assertJsonPath('data.status', 'completed')->assertJsonPath('data.completed_at', '2026-12-22T10:05:00+00:00')
        ->assertJsonPath('data.duration_minutes', 95)->assertJsonPath('data.checklist', ['done' => 2, 'total' => 2]);
    expect(etatDuLot()->condition->value)->toBe('clean')->and(etatDuLot()->last_cleaned_at->toIso8601String())->toBe('2026-12-22T10:05:00+00:00');

    agir($id, 'inspect')->assertOk()
        ->assertJsonPath('data.status', 'inspected')->assertJsonPath('data.inspected_at', '2026-12-22T10:05:00+00:00')
        ->assertJsonPath('data.inspected_by.user_id', $this->titulaire->id)->assertJsonPath('data.duration_minutes', 95);
    expect(etatDuLot()->condition->value)->toBe('inspected');
});

it('rouvre une tâche terminée : retour en cours, lot sale, nettoyage non daté de nouveau', function (): void {
    $id = creerTacheAvecLot()['id'];
    agir($id, 'start')->assertOk();
    agir($id, 'complete')->assertOk();

    agir($id, 'reopen')->assertOk()->assertJsonPath('data.status', 'in_progress')->assertJsonPath('data.completed_at', null)->assertJsonPath('data.duration_minutes', null);
    expect(etatDuLot()->condition->value)->toBe('dirty');
});

it('annule une tâche en attente ou en cours, jamais une tâche terminée', function (): void {
    $enAttente = creerTacheAvecLot()['id'];
    $enCours = creerTacheAvecLot()['id'];
    $terminee = creerTacheAvecLot()['id'];
    agir($enCours, 'start')->assertOk();
    agir($terminee, 'start')->assertOk();
    agir($terminee, 'complete')->assertOk();

    agir($enAttente, 'cancel')->assertOk()->assertJsonPath('data.status', 'cancelled');
    agir($enCours, 'cancel')->assertOk()->assertJsonPath('data.status', 'cancelled');
    agir($terminee, 'cancel')->assertConflict()->assertJsonPath('code', 'housekeeping_invalid_transition');
    expect(H::enBase($this->org, $terminee)->status->value)->toBe('completed');
});

it('refuse chaque transition hors de son statut de départ', function (): void {
    $id = creerTacheAvecLot()['id'];
    foreach (['complete', 'inspect', 'reopen'] as $action) {
        agir($id, $action)->assertConflict()->assertJsonPath('code', 'housekeeping_invalid_transition');
    }
    agir($id, 'start')->assertOk();
    foreach (['start', 'inspect', 'reopen'] as $action) {
        agir($id, $action)->assertConflict()->assertJsonPath('code', 'housekeeping_invalid_transition');
    }
    agir($id, 'complete')->assertOk();
    agir($id, 'complete')->assertConflict();
    agir($id, 'start')->assertConflict();
    agir($id, 'inspect')->assertOk();
    foreach (['start', 'complete', 'inspect', 'reopen', 'cancel'] as $action) {
        agir($id, $action)->assertConflict()->assertJsonPath('code', 'housekeeping_invalid_transition');
    }
    expect(H::enBase($this->org, $id)->status->value)->toBe('inspected');
});

it('ne coche la checklist que pendant que la tâche est en cours', function (): void {
    $tache = creerTacheAvecLot();
    $id = $tache['id'];
    $element = $tache['items'][0]['id'];
    $url = H::url($this->org, "/tasks/{$id}/items/{$element}");

    $this->patchJson($url, ['done' => true])->assertConflict()->assertJsonPath('code', 'housekeeping_checklist_locked');
    agir($id, 'start')->assertOk();
    $this->patchJson($url, ['done' => true])->assertOk()->assertJsonPath('data.items.0.done', true);
    $this->patchJson($url, ['done' => false])->assertOk()->assertJsonPath('data.items.0.done', false)->assertJsonPath('data.checklist.done', 0);
    $this->patchJson($url, ['done' => 'peut-être'])->assertUnprocessable()->assertJsonValidationErrors(['done']);
    $this->patchJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['done']);
    $this->patchJson(H::url($this->org, "/tasks/{$id}/items/0199f5d2-0000-7000-8000-000000000001"), ['done' => true])->assertNotFound()->assertJsonPath('code', 'housekeeping_item_not_found');

    $autre = creerTacheAvecLot();
    agir($autre['id'], 'start')->assertOk();
    $this->patchJson(H::url($this->org, "/tasks/{$id}/items/{$autre['items'][0]['id']}"), ['done' => true])->assertNotFound()->assertJsonPath('code', 'housekeeping_item_not_found');
});

it('ne touche pas l\'état d\'un lot hors service et ne crée aucun état pour un logement entier', function (): void {
    $this->putJson(H::url($this->org, "/rooms/{$this->lot->id}/condition"), ['condition' => 'out_of_service', 'note' => 'Fuite sous évier'])->assertOk();
    $id = creerTacheAvecLot()['id'];
    agir($id, 'start')->assertOk();
    agir($id, 'complete')->assertOk();

    expect(etatDuLot()->condition->value)->toBe('out_of_service')->and(etatDuLot()->note)->toBe('Fuite sous évier')->and(etatDuLot()->last_cleaned_at)->not->toBeNull();

    $entier = $this->postJson(H::url($this->org, '/tasks'), H::corps($this->site->id))->assertCreated()->json('data.id');
    agir($entier, 'start')->assertOk();
    agir($entier, 'complete')->assertOk();
    expect(C::dans($this->org, fn (): int => RoomState::query()->count()))->toBe(1);
});

it('assigne, réassigne et retire le responsable d\'une tâche ouverte', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    C::dans($this->org, fn () => OrganizationMember::query()->where('user_id', $membre->id)->update(['first_name' => 'Moussa', 'last_name' => 'Diallo']));
    $comptable = C::membre($this->org, MemberRole::Accountant);
    $id = creerTacheAvecLot()['id'];
    $url = H::url($this->org, "/tasks/{$id}/assign");

    $this->postJson($url, ['assignee_user_id' => $membre->id])->assertOk()->assertJsonPath('data.assignee.name', 'Moussa Diallo')->assertJsonPath('data.assigned_at', '2026-12-22T08:30:00+00:00');
    $this->postJson($url, ['assignee_user_id' => $comptable->id])->assertUnprocessable()->assertJsonPath('code', 'housekeeping_assignee_invalid');
    $this->postJson($url, ['assignee_user_id' => 'pas-un-uuid'])->assertUnprocessable()->assertJsonValidationErrors(['assignee_user_id']);
    $this->postJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['assignee_user_id']);
    $this->postJson($url, ['assignee_user_id' => null])->assertOk()->assertJsonPath('data.assignee', null)->assertJsonPath('data.assigned_at', null);

    agir($id, 'start')->assertOk();
    agir($id, 'complete')->assertOk();
    $this->postJson($url, ['assignee_user_id' => $membre->id])->assertConflict()->assertJsonPath('code', 'housekeeping_task_closed');
});
