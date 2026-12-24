<?php

declare(strict_types=1);

use App\Modules\Incidents\Models\Incident;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Leases\LeasesReadContext as R;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-25 23:30:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->site = C::site($this->org, ['name' => 'Résidence Les Pins']);
    $this->lot = C::lot($this->org, $this->site, 'apartment', ['reference' => 'A12']);
    $this->actingAs($this->titulaire);
});

it('crée un incident : déclarant et date de l\'organisation, statut en attente, bail en cours du lot', function (): void {
    $bail = R::bailSigne($this->org, ['starts_on' => '2026-01-01', 'ends_on' => '2029-01-01']);
    R::occuper($this->org, $bail, $this->lot, ['valid_from' => '2026-01-01', 'is_main' => true]);
    $inspection = (string) Str::uuid7();
    $element = (string) Str::uuid7();

    $reponse = $this->postJson(I::url($this->org), I::incident($this->lot->id, [
        'condition' => 'damaged',
        'condition_note' => 'Joint abîmé',
        'inspection_id' => $inspection,
        'inspection_element_id' => $element,
        'priority' => 'high',
    ]))->assertCreated();

    $reponse->assertJsonPath('data.status', 'pending')
        ->assertJsonPath('data.priority', 'high')
        ->assertJsonPath('data.description', 'Fuite sous l\'évier')
        ->assertJsonPath('data.zone', 'Cuisine')
        ->assertJsonPath('data.element', 'Plomberie')
        ->assertJsonPath('data.condition', 'damaged')
        ->assertJsonPath('data.condition_note', 'Joint abîmé')
        ->assertJsonPath('data.inspection_id', $inspection)
        ->assertJsonPath('data.inspection_element_id', $element)
        ->assertJsonPath('data.unit_id', $this->lot->id)
        ->assertJsonPath('data.unit.id', $this->lot->id)
        ->assertJsonPath('data.unit.reference', 'A12')
        ->assertJsonPath('data.unit.property_name', 'Résidence Les Pins')
        ->assertJsonPath('data.lease_id', $bail->id)
        ->assertJsonPath('data.reporter.id', $this->titulaire->id)
        ->assertJsonPath('data.reporter.name', 'Awa Diallo')
        ->assertJsonPath('data.reported_on', '2026-11-26')
        ->assertJsonPath('data.resolved_on', null)
        ->assertJsonPath('data.task_count', 0)
        ->assertJsonPath('data.lock_version', 1);
    expect($reponse->json('data.unit.city'))->toBeString()
        ->and($reponse->json('data.created_at'))->toBe(CarbonImmutable::now()->toIso8601String());

    $enBase = I::enBase($this->org, $reponse->json('data.id'));
    expect($enBase->property_id)->toBe($this->site->id)->and($enBase->organization_id)->toBe($this->org->id);
    expect(AuditLog::query()->where('subject_id', $enBase->id)->exists())->toBeTrue();
});

it('laisse bail et déclarant vides quand le lot n\'est pas loué ou que le déclarant n\'est plus membre', function (): void {
    $id = $this->postJson(I::url($this->org), I::incident($this->lot->id))->assertCreated()->assertJsonPath('data.lease_id', null)->json('data.id');
    $autre = I::creer($this->org, ['unit_id' => $this->lot->id, 'reported_by_user_id' => (string) Str::uuid7()]);

    $this->getJson(I::url($this->org, "/{$autre->id}"))->assertOk()->assertJsonPath('data.reporter', null);
    $this->getJson(I::url($this->org, "/{$id}"))->assertOk()->assertJsonPath('data.reporter.name', 'Awa Diallo');
});

it('ignore les champs non autorisés : organisation, déclarant, statut, dates, bail, version', function (): void {
    $autre = C::organisation();
    $intrus = (string) Str::uuid7();

    $id = $this->postJson(I::url($this->org), I::incident($this->lot->id, [
        'organization_id' => $autre->id,
        'reported_by_user_id' => $intrus,
        'status' => 'resolved',
        'reported_on' => '2020-01-01',
        'resolved_on' => '2020-01-02',
        'lease_id' => $intrus,
        'property_id' => $intrus,
        'lock_version' => 9,
    ]))->assertCreated()->json('data.id');

    $incident = I::enBase($this->org, $id);
    expect($incident->organization_id)->toBe($this->org->id)
        ->and($incident->reported_by_user_id)->toBe($this->titulaire->id)
        ->and($incident->status->value)->toBe('pending')
        ->and($incident->reported_on->toDateString())->toBe('2026-11-26')
        ->and($incident->resolved_on)->toBeNull()
        ->and($incident->lease_id)->toBeNull()
        ->and($incident->property_id)->toBe($this->site->id)
        ->and($incident->lock_version)->toBe(1);
});

it('rejoue une création par client_id : même contenu rend l\'incident, autre contenu est refusé', function (): void {
    $client = (string) Str::uuid7();
    $corps = I::incident($this->lot->id, ['client_id' => $client]);

    $id = $this->postJson(I::url($this->org), $corps)->assertCreated()->json('data.id');
    $this->postJson(I::url($this->org), $corps)->assertOk()->assertJsonPath('data.id', $id);
    $this->postJson(I::url($this->org), [...$corps, 'description' => 'Autre description'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');
    $this->postJson(I::url($this->org), [...$corps, 'priority' => 'low'])->assertConflict()->assertJsonPath('code', 'idempotency_key_reused');

    expect(C::dans($this->org, fn (): int => Incident::query()->count()))->toBe(1);
});

it('un même client_id dans deux organisations crée deux incidents', function (): void {
    $client = (string) Str::uuid7();
    $this->postJson(I::url($this->org), I::incident($this->lot->id, ['client_id' => $client]))->assertCreated();

    $autre = C::organisation();
    $lotAutre = C::lot($autre, C::site($autre));
    C::changerDeCompte($this, C::titulaire($autre));
    $this->postJson(I::url($autre), I::incident($lotAutre->id, ['client_id' => $client]))->assertCreated();
});

it('refuse un lot inconnu ou d\'une autre organisation : 422 incident_unit_invalid', function (): void {
    $autre = C::organisation();
    $lotAutre = C::lot($autre, C::site($autre));

    foreach ([(string) Str::uuid7(), $lotAutre->id] as $unite) {
        $this->postJson(I::url($this->org), I::incident($unite))->assertUnprocessable()->assertJsonPath('code', 'incident_unit_invalid');
    }

    expect(C::dans($this->org, fn (): int => Incident::query()->count()))->toBe(0);
});

it('valide les champs : requis, énumérations, longueurs', function (array $changement, string $champ): void {
    $this->postJson(I::url($this->org), [...I::incident($this->lot->id), ...$changement])->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'lot absent' => [['unit_id' => null], 'unit_id'],
    'lot non uuid' => [['unit_id' => 'abc'], 'unit_id'],
    'zone absente' => [['zone' => null], 'zone'],
    'zone trop longue' => [['zone' => str_repeat('z', 81)], 'zone'],
    'élément absent' => [['element' => null], 'element'],
    'élément trop long' => [['element' => str_repeat('e', 121)], 'element'],
    'état inconnu' => [['condition' => 'cassé'], 'condition'],
    'note trop longue' => [['condition_note' => str_repeat('n', 501)], 'condition_note'],
    'inspection non uuid' => [['inspection_id' => 'x'], 'inspection_id'],
    'élément d\'inspection non uuid' => [['inspection_element_id' => 'x'], 'inspection_element_id'],
    'priorité absente' => [['priority' => null], 'priority'],
    'priorité inconnue' => [['priority' => 'urgent'], 'priority'],
    'description absente' => [['description' => null], 'description'],
    'description trop courte' => [['description' => 'ab'], 'description'],
    'description trop longue' => [['description' => str_repeat('d', 1001)], 'description'],
    'client non uuid' => [['client_id' => 'x'], 'client_id'],
]);

it('accepte les bornes de longueur et les champs facultatifs vides', function (): void {
    $this->postJson(I::url($this->org), I::incident($this->lot->id, [
        'zone' => str_repeat('z', 80),
        'element' => str_repeat('e', 120),
        'description' => str_repeat('d', 1000),
        'condition' => null,
        'condition_note' => null,
    ]))->assertCreated()->assertJsonPath('data.condition', null)->assertJsonPath('data.condition_note', null);
});
