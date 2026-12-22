<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\MemberRole;
use Carbon\CarbonImmutable;
use Tests\Feature\Housekeeping\HousekeepingContext as H;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 08:30:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org);
    $this->actingAs($this->titulaire);
});

function assigneeDe(string $id): ?string
{
    return H::enBase(test()->org, $id)->assignee_user_id;
}

it('répartit les tâches libres entre les membres éligibles, jamais au comptable', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    $comptable = C::membre($this->org, MemberRole::Accountant);
    $lundi = ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-22'];
    $mardi = ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-23'];
    $taches = [H::creer($this->org, $lundi), H::creer($this->org, $lundi), H::creer($this->org, $mardi), H::creer($this->org, $mardi)];
    $annulee = H::creer($this->org, [...$lundi, 'status' => 'cancelled']);
    $enCours = H::creer($this->org, [...$lundi, 'status' => 'in_progress']);

    $this->postJson(H::url($this->org, '/tasks/auto-assign'))->assertOk()->assertJsonPath('data.assigned', 4);

    $parMembre = array_count_values(array_map(fn ($t): string => (string) assigneeDe($t->id), $taches));
    expect($parMembre)->toHaveCount(2)->and($parMembre[$membre->id])->toBe(2)->and($parMembre[$this->titulaire->id])->toBe(2)
        ->and(assigneeDe($taches[0]->id))->not->toBe(assigneeDe($taches[1]->id))
        ->and(assigneeDe($taches[2]->id))->not->toBe(assigneeDe($taches[3]->id))
        ->and(assigneeDe($annulee->id))->toBeNull()->and(assigneeDe($enCours->id))->toBeNull()
        ->and(in_array($comptable->id, array_map(fn ($t): ?string => assigneeDe($t->id), $taches), true))->toBeFalse()
        ->and(H::enBase($this->org, $taches[0]->id)->assigned_at)->not->toBeNull();

    $this->postJson(H::url($this->org, '/tasks/auto-assign'))->assertOk()->assertJsonPath('data.assigned', 0);
});

it('tient compte de la charge déjà confiée et sert d\'abord les tâches urgentes', function (): void {
    $membre = C::membre($this->org, MemberRole::Manager);
    $jour = ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-22'];
    H::creer($this->org, [...$jour, 'assignee_user_id' => $this->titulaire->id, 'status' => 'in_progress']);
    H::creer($this->org, [...$jour, 'assignee_user_id' => $this->titulaire->id]);
    $basse = H::creer($this->org, [...$jour, 'priority' => 'low']);
    $urgente = H::creer($this->org, [...$jour, 'priority' => 'urgent']);

    $this->postJson(H::url($this->org, '/tasks/auto-assign'))->assertOk()->assertJsonPath('data.assigned', 2);

    expect(assigneeDe($urgente->id))->toBe($membre->id)->and(assigneeDe($basse->id))->toBe($membre->id);
});

it('ne fait rien sans tâche libre', function (): void {
    $this->postJson(H::url($this->org, '/tasks/auto-assign'))->assertOk()->assertJsonPath('data.assigned', 0);
});

it('ne répartit pas les tâches d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $etrangere = H::creer($autre);
    $propre = H::creer($this->org, ['property_id' => $this->site->id]);

    $this->postJson(H::url($this->org, '/tasks/auto-assign'))->assertOk()->assertJsonPath('data.assigned', 1);

    expect(assigneeDe($propre->id))->toBe($this->titulaire->id)->and(H::enBase($autre, $etrangere->id)->assignee_user_id)->toBeNull();
});
