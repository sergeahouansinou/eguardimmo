<?php

declare(strict_types=1);

use App\Modules\Incidents\Contracts\InspectionElementSource;
use App\Modules\Incidents\Data\InspectionElementData;
use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Str;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->site = C::site($this->org, ['name' => 'Résidence Les Pins']);
    $this->lot = C::lot($this->org, $this->site, 'apartment', ['reference' => 'A12']);
    $this->actingAs(C::titulaire($this->org));
});

it('rend une liste vide tant que le registre des éléments d\'état des lieux n\'est pas raccordé', function (): void {
    $this->getJson(I::url($this->org, '/elements'))->assertOk()->assertExactJson(['data' => []]);
    $this->getJson(I::url($this->org, "/elements?unit_id={$this->lot->id}&limit=10"))->assertOk()->assertExactJson(['data' => []]);

    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));
    $this->getJson(I::url($this->org, '/elements'))->assertOk()->assertExactJson(['data' => []]);
});

it('valide les paramètres', function (string $requete, string $champ): void {
    $this->getJson(I::url($this->org, "/elements?{$requete}"))->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'lot non uuid' => ['unit_id=abc', 'unit_id'],
    'limite nulle' => ['limit=0', 'limit'],
    'limite trop grande' => ['limit=101', 'limit'],
]);

it('sert les éléments d\'une source branchée, enrichis du lot, et lui transmet le filtre et la limite', function (): void {
    $inspection = (string) Str::uuid7();
    $element = (string) Str::uuid7();
    $source = new class($inspection, $element, $this->lot->id) implements InspectionElementSource
    {
        /** @var list<array{?string, int}> */
        public array $appels = [];

        public function __construct(private string $inspection, private string $element, private string $unite) {}

        public function list(?string $unitId, int $limit): array
        {
            $this->appels[] = [$unitId, $limit];

            return [
                new InspectionElementData($this->element, $this->inspection, $this->unite, 'Cuisine', 'Plomberie', IncidentCondition::Damaged),
                new InspectionElementData((string) Str::uuid7(), $this->inspection, $this->unite, 'Salon', 'Fenêtre', null),
            ];
        }
    };
    app()->instance(InspectionElementSource::class, $source);

    $this->getJson(I::url($this->org, "/elements?unit_id={$this->lot->id}&limit=7"))->assertOk()
        ->assertJsonCount(2, 'data')
        ->assertJsonPath('data.0.id', $element)
        ->assertJsonPath('data.0.inspection_id', $inspection)
        ->assertJsonPath('data.0.unit_id', $this->lot->id)
        ->assertJsonPath('data.0.unit', ['id' => $this->lot->id, 'reference' => 'A12', 'property_name' => 'Résidence Les Pins'])
        ->assertJsonPath('data.0.zone', 'Cuisine')
        ->assertJsonPath('data.0.element', 'Plomberie')
        ->assertJsonPath('data.0.condition', 'damaged')
        ->assertJsonPath('data.1.condition', null);

    $this->getJson(I::url($this->org, '/elements'))->assertOk();
    expect($source->appels)->toBe([[$this->lot->id, 7], [null, 50]]);
});
