<?php

declare(strict_types=1);

use App\Modules\Incidents\Enums\IncidentStatus;
use App\Modules\Planning\Models\PlanningTask;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-25 23:30:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->lot = C::lot($this->org, C::site($this->org));
    $this->actingAs(C::titulaire($this->org));
    $this->incident = I::creer($this->org, ['unit_id' => $this->lot->id]);
});

it('change le statut : version incrémentée, journal d\'activité, date de résolution posée le jour du changement', function (): void {
    $url = I::url($this->org, "/{$this->incident->id}/status");

    $this->patchJson($url, ['status' => 'in_progress', 'lock_version' => 1])->assertOk()
        ->assertJsonPath('data.id', $this->incident->id)
        ->assertJsonPath('data.status', 'in_progress')
        ->assertJsonPath('data.resolved_on', null)
        ->assertJsonPath('data.lock_version', 2);

    $this->patchJson($url, ['status' => 'resolved', 'lock_version' => 2])->assertOk()
        ->assertJsonPath('data.status', 'resolved')
        ->assertJsonPath('data.resolved_on', '2026-11-26')
        ->assertJsonPath('data.lock_version', 3);
    expect(I::enBase($this->org, $this->incident->id)->resolved_on?->toDateString())->toBe('2026-11-26');

    $this->patchJson($url, ['status' => 'pending', 'lock_version' => 3])->assertOk()
        ->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.resolved_on', null)
        ->assertJsonPath('data.lock_version', 4);
    expect(I::enBase($this->org, $this->incident->id)->resolved_on)->toBeNull();

    expect(AuditLog::query()->where('subject_id', $this->incident->id)->count())->toBeGreaterThanOrEqual(2);
});

it('permet toute transition entre les cinq statuts', function (): void {
    $url = I::url($this->org, "/{$this->incident->id}/status");
    $version = 1;
    $parcours = [IncidentStatus::Cancelled, IncidentStatus::Resolved, IncidentStatus::Ignored, IncidentStatus::InProgress, IncidentStatus::Pending, IncidentStatus::Resolved, IncidentStatus::Pending];

    foreach ($parcours as $cible) {
        $this->patchJson($url, ['status' => $cible->value, 'lock_version' => $version++])->assertOk()->assertJsonPath('data.status', $cible->value);
    }

    expect(I::enBase($this->org, $this->incident->id)->lock_version)->toBe(8);
});

it('refuse un statut identique : 409 incident_status_unchanged, sans toucher à la version', function (): void {
    $this->patchJson(I::url($this->org, "/{$this->incident->id}/status"), ['status' => 'pending', 'lock_version' => 1])
        ->assertConflict()->assertJsonPath('code', 'incident_status_unchanged');

    expect(I::enBase($this->org, $this->incident->id)->lock_version)->toBe(1);
});

it('refuse une version périmée : 409 incident_version_conflict', function (): void {
    $url = I::url($this->org, "/{$this->incident->id}/status");
    $this->patchJson($url, ['status' => 'in_progress', 'lock_version' => 1])->assertOk();

    $this->patchJson($url, ['status' => 'resolved', 'lock_version' => 1])->assertConflict()->assertJsonPath('code', 'incident_version_conflict');
    $this->patchJson($url, ['status' => 'in_progress', 'lock_version' => 1])->assertConflict()->assertJsonPath('code', 'incident_version_conflict');

    $incident = I::enBase($this->org, $this->incident->id);
    expect($incident->status)->toBe(IncidentStatus::InProgress)->and($incident->lock_version)->toBe(2);
});

it('valide le corps : statut connu et version requise', function (array $corps, string $champ): void {
    $this->patchJson(I::url($this->org, "/{$this->incident->id}/status"), $corps)->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'statut absent' => [['lock_version' => 1], 'status'],
    'statut inconnu' => [['status' => 'closed', 'lock_version' => 1], 'status'],
    'version absente' => [['status' => 'resolved'], 'lock_version'],
    'version nulle' => [['status' => 'resolved', 'lock_version' => 0], 'lock_version'],
    'version non numérique' => [['status' => 'resolved', 'lock_version' => 'x'], 'lock_version'],
]);

it('ignore les champs non autorisés du changement de statut', function (): void {
    $this->patchJson(I::url($this->org, "/{$this->incident->id}/status"), ['status' => 'in_progress', 'lock_version' => 1, 'resolved_on' => '2020-01-01', 'description' => 'Changée', 'priority' => 'low'])->assertOk();

    $incident = I::enBase($this->org, $this->incident->id);
    expect($incident->resolved_on)->toBeNull()->and($incident->description)->toBe($this->incident->description)->and($incident->priority)->toBe($this->incident->priority);
});

it('supprime logiquement : 204, introuvable ensuite, ligne et liens conservés, tâches de Planning intactes', function (): void {
    $tache = $this->postJson(I::url($this->org, "/{$this->incident->id}/tasks"), ['title' => 'Réparer la fuite', 'due_on' => '2026-12-01'])->assertCreated()->json('data');

    $this->deleteJson(I::url($this->org, "/{$this->incident->id}"))->assertNoContent();

    $this->getJson(I::url($this->org, "/{$this->incident->id}"))->assertNotFound()->assertJsonPath('code', 'incident_not_found');
    $this->deleteJson(I::url($this->org, "/{$this->incident->id}"))->assertNotFound();
    $this->getJson(I::url($this->org))->assertOk()->assertJsonCount(0, 'data')->assertJsonPath('meta.counts.total', 0);

    expect(I::enBase($this->org, $this->incident->id)->trashed())->toBeTrue()
        ->and(C::dans($this->org, fn (): int => DB::table('incident_tasks')->where('incident_id', $this->incident->id)->count()))->toBe(1)
        ->and(C::dans($this->org, fn (): bool => PlanningTask::query()->whereKey($tache['id'])->exists()))->toBeTrue();
    $this->getJson(P::url($this->org, "/tasks/{$tache['id']}"))->assertOk()->assertJsonPath('data.status', 'open');
    expect(AuditLog::query()->where('subject_id', $this->incident->id)->where('action', 'like', '%deleted')->exists())->toBeTrue();
});
