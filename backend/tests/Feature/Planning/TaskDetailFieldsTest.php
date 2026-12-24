<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Tests\Feature\Planning\PlanningContext as P;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->actingAs($this->titulaire);
});

it('rend créateur, date de création, rôle du responsable et auteur de la clôture', function (): void {
    $membre = C::membre($this->org, MemberRole::Admin);
    $id = $this->postJson(P::url($this->org, '/tasks'), P::tache(['assignee_user_id' => $membre->id]))->assertCreated()->json('data.id');
    $this->postJson(P::url($this->org, "/tasks/{$id}/complete"))->assertOk();

    $tache = $this->getJson(P::url($this->org, "/tasks/{$id}"))->assertOk()->json('data');

    expect($tache['created_by'])->toBe(['user_id' => $this->titulaire->id, 'name' => $tache['created_by']['name']])
        ->and($tache['created_by']['name'])->toBeString()->not->toBe('')
        ->and($tache['created_at'])->toBe('2026-11-20T09:00:00+00:00')
        ->and($tache['assignee'])->toMatchArray(['user_id' => $membre->id, 'role' => 'admin'])
        ->and($tache['done_by'])->toBe(['user_id' => $this->titulaire->id, 'name' => $tache['created_by']['name']]);
    expect($this->getJson(P::url($this->org, '/tasks'))->assertOk()->json('data.0'))->toBe($tache);
});

it('laisse vides le responsable et l\'auteur de clôture d\'une tâche ouverte sans responsable', function (): void {
    $tache = $this->postJson(P::url($this->org, '/tasks'), P::tache())->assertCreated()->json('data');

    expect($tache['assignee'])->toBeNull()->and($tache['done_by'])->toBeNull();
});

it('liste aussi les tâches annulées avec with_cancelled, et pas sinon', function (): void {
    $ouverte = $this->postJson(P::url($this->org, '/tasks'), P::tache(['title' => 'Ouverte']))->json('data.id');
    $annulee = $this->postJson(P::url($this->org, '/tasks'), P::tache(['title' => 'Annulée']))->json('data.id');
    $this->postJson(P::url($this->org, "/tasks/{$annulee}/cancel"))->assertOk();

    expect(array_column($this->getJson(P::url($this->org, '/tasks'))->json('data'), 'id'))->toBe([$ouverte])
        ->and(array_column($this->getJson(P::url($this->org, '/tasks?with_cancelled=1'))->json('data'), 'id'))->toEqualCanonicalizing([$ouverte, $annulee])
        ->and(array_column($this->getJson(P::url($this->org, '/tasks?status=cancelled'))->json('data'), 'id'))->toBe([$annulee]);
});

it('cherche aussi par nom du responsable', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    $confiee = $this->postJson(P::url($this->org, '/tasks'), P::tache(['title' => 'Sans rapport', 'assignee_user_id' => $membre->id]))->json('data.id');
    $this->postJson(P::url($this->org, '/tasks'), P::tache(['title' => 'Autre']))->assertCreated();
    $nom = (string) $this->getJson(P::url($this->org, "/tasks/{$confiee}"))->json('data.assignee.name');

    expect(array_column($this->getJson(P::url($this->org, '/tasks?q='.rawurlencode(mb_substr($nom, 0, 4))))->assertOk()->json('data'), 'id'))->toBe([$confiee]);
    $this->getJson(P::url($this->org, '/tasks?q=zzzzzz'))->assertOk()->assertJsonPath('data', []);
    $this->getJson(P::url($this->org, '/tasks?search_in=assignee&q='.rawurlencode(mb_substr($nom, 0, 4))))->assertOk()->assertJsonCount(1, 'data');
});
