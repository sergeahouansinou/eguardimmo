<?php

declare(strict_types=1);

use Carbon\CarbonImmutable;
use Tests\Feature\Housekeeping\HousekeepingContext as H;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 08:30:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org, ['name' => 'Logement meublé']);
    $this->chambre1 = C::lot($this->org, $this->site, attributs: ['reference' => 'Chambre 1']);
    $this->chambre2 = C::lot($this->org, $this->site, attributs: ['reference' => 'Chambre 2']);
    $this->actingAs($this->titulaire);
});

it('liste tous les lots avec leur état, propre par défaut', function (): void {
    $this->putJson(H::url($this->org, "/rooms/{$this->chambre2->id}/condition"), ['condition' => 'dirty', 'note' => 'Départ du 22/11'])->assertOk();

    $reponse = $this->getJson(H::url($this->org, '/rooms'))->assertOk();

    expect($reponse->json('data'))->toBe([
        ['unit_id' => $this->chambre1->id, 'reference' => 'Chambre 1', 'property' => ['id' => $this->site->id, 'name' => 'Logement meublé'], 'condition' => 'clean', 'note' => null, 'last_cleaned_at' => null],
        ['unit_id' => $this->chambre2->id, 'reference' => 'Chambre 2', 'property' => ['id' => $this->site->id, 'name' => 'Logement meublé'], 'condition' => 'dirty', 'note' => 'Départ du 22/11', 'last_cleaned_at' => null],
    ]);
});

it('filtre les lots par état et par recherche', function (): void {
    $this->putJson(H::url($this->org, "/rooms/{$this->chambre2->id}/condition"), ['condition' => 'unavailable', 'note' => 'Bloquée'])->assertOk();
    $refs = fn (string $q): array => array_column($this->getJson(H::url($this->org, "/rooms{$q}"))->assertOk()->json('data'), 'reference');

    expect($refs('?condition=unavailable'))->toBe(['Chambre 2'])->and($refs('?condition=clean'))->toBe(['Chambre 1'])
        ->and($refs('?condition=dirty'))->toBe([])->and($refs('?q=chambre 1'))->toBe(['Chambre 1'])->and($refs('?q=meuble'))->toBe(['Chambre 1', 'Chambre 2']);
    $this->getJson(H::url($this->org, '/rooms?condition=sale'))->assertUnprocessable();
});

it('pose l\'état d\'un lot et le rend, en validant la saisie', function (): void {
    $url = H::url($this->org, "/rooms/{$this->chambre1->id}/condition");

    $this->putJson($url, ['condition' => 'out_of_service', 'note' => '  Fuite sous évier  '])->assertOk()->assertJsonPath('data.condition', 'out_of_service')->assertJsonPath('data.note', 'Fuite sous évier');
    $this->putJson($url, ['condition' => 'clean'])->assertOk()->assertJsonPath('data.condition', 'clean')->assertJsonPath('data.note', null);
    $this->putJson($url, ['condition' => 'sale'])->assertUnprocessable()->assertJsonValidationErrors(['condition']);
    $this->putJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['condition']);
    $this->putJson($url, ['condition' => 'dirty', 'note' => str_repeat('a', 121)])->assertUnprocessable()->assertJsonValidationErrors(['note']);
    $this->putJson($url, ['condition' => 'dirty', 'note' => '<b>'])->assertUnprocessable()->assertJsonValidationErrors(['note']);
});

it('ne pose jamais l\'état d\'un lot d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $lotEtranger = C::lot($autre, C::site($autre));

    $this->putJson(H::url($this->org, "/rooms/{$lotEtranger->id}/condition"), ['condition' => 'dirty'])->assertNotFound()->assertJsonPath('code', 'unit_not_found');
    expect($this->getJson(H::url($this->org, '/rooms'))->json('data.*.unit_id'))->not->toContain($lotEtranger->id);
});

it('calcule le bilan du jour : statuts, types, taux, durée moyenne et écart avec la veille', function (): void {
    $jour = ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-22'];
    H::creer($this->org, [...$jour, 'status' => 'pending', 'cleaning_type' => 'departure']);
    H::creer($this->org, [...$jour, 'status' => 'in_progress', 'cleaning_type' => 'stay', 'started_at' => '2026-12-22 08:00:00']);
    H::creer($this->org, [...$jour, 'status' => 'completed', 'cleaning_type' => 'departure', 'started_at' => '2026-12-22 08:00:00', 'completed_at' => '2026-12-22 08:40:00']);
    H::creer($this->org, [...$jour, 'status' => 'inspected', 'cleaning_type' => 'inspection', 'started_at' => '2026-12-22 08:00:00', 'completed_at' => '2026-12-22 09:00:00', 'inspected_at' => '2026-12-22 09:30:00']);
    H::creer($this->org, [...$jour, 'status' => 'cancelled', 'cleaning_type' => 'deep']);
    H::creer($this->org, ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-21', 'status' => 'completed']);
    H::creer($this->org, ['property_id' => $this->site->id, 'scheduled_on' => '2026-12-23', 'status' => 'pending']);

    $this->getJson(H::url($this->org, '/stats'))->assertOk()->assertExactJson(['data' => [
        'date' => '2026-12-22',
        'by_status' => ['pending' => 1, 'in_progress' => 1, 'completed' => 1, 'inspected' => 1, 'cancelled' => 1],
        'by_type' => ['departure' => 2, 'stay' => 1, 'deep' => 0, 'turndown' => 0, 'inspection' => 1],
        'total' => 4, 'done' => 2, 'completion_rate' => 50, 'done_versus_previous_day' => 1, 'average_duration_minutes' => 50,
    ]]);
    $this->getJson(H::url($this->org, '/stats?date=2026-12-25'))->assertOk()->assertJsonPath('data.total', 0)->assertJsonPath('data.completion_rate', 0)->assertJsonPath('data.average_duration_minutes', null);
    $this->getJson(H::url($this->org, '/stats?date=hier'))->assertUnprocessable();
});

it('ne compte jamais les tâches d\'une autre organisation dans le bilan', function (): void {
    $autre = C::organisation();
    H::creer($autre, ['scheduled_on' => '2026-12-22', 'status' => 'completed']);

    $this->getJson(H::url($this->org, '/stats'))->assertOk()->assertJsonPath('data.total', 0);
});
