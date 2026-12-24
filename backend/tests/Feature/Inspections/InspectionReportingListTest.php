<?php

declare(strict_types=1);

use App\Modules\Inspections\Models\Inspection;
use App\Modules\Inspections\Models\InspectionElement;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Str;
use Tests\Feature\Leases\LeasesContext as L;
use Tests\Feature\Properties\PropertiesContext as P;
use Tests\Feature\Rent\RentContext as C;
use Tests\Feature\Reporting\ReportingContext as R;
use Tests\Feature\Tenant\TenantWriteContext as W;

beforeEach(function (): void {
    C::preparer($this);
    $this->org = C::organisation();
    ['bail' => $this->bail] = C::bail($this->org);
    P::changerDeCompte($this, L::titulaire($this->org));
    $this->etat = fn (array $attributs = [], int $elements = 0): string => L::dans($this->org, function () use ($attributs, $elements): string {
        $etat = Inspection::factory()->create(['lease_id' => $this->bail->id, 'created_by_user_id' => L::titulaire($this->org)->id, ...$attributs]);

        for ($rang = 1; $rang <= $elements; $rang++) {
            InspectionElement::query()->create(['inspection_id' => $etat->id, 'zone' => 'Salon', 'type' => 'Murs', 'condition' => 'ok', 'position' => $rang, 'client_id' => (string) Str::uuid7()]);
        }

        return $etat->id;
    });
    $this->liste = fn (string $chemin = ''): array => $this->getJson(R::url($this->org, '/inspections'.$chemin))->assertOk()->json();
});

it('ajoute référence, statut, nombre d\'éléments et conformité aux lignes et filtre par statut', function (): void {
    $brouillon = ($this->etat)(['stored_file_id' => null, 'reference' => 'INS-000001'], 2);
    $enregistre = ($this->etat)(['reference' => 'INS-000002', 'kind' => 'exit', 'exit_matches_entry' => true, 'signatories' => [
        ['name' => 'Agent Immo', 'capacity' => 'Mandataire', 'date' => '2026-11-10', 'outcome' => 'signed'],
        ['name' => 'Locataire', 'capacity' => 'Locataire', 'date' => '2026-11-10', 'outcome' => 'refused', 'refusal_reason' => 'Désaccord'],
    ]], 1);
    $publie = ($this->etat)(['reference' => 'INS-000003', 'published_at' => now(), 'published_by_user_id' => (string) Str::uuid7()]);

    $reponse = ($this->liste)();
    $lignes = collect($reponse['data'])->keyBy('id');

    expect($lignes[$brouillon])->toMatchArray(['reference' => 'INS-000001', 'status' => 'in_progress', 'elements_count' => 2, 'exit_matches_entry' => null, 'signatories' => 0, 'state' => 'unsigned'])
        ->and($lignes[$enregistre])->toMatchArray(['reference' => 'INS-000002', 'status' => 'recorded', 'elements_count' => 1, 'exit_matches_entry' => true, 'signatories' => 1, 'state' => 'signed'])
        ->and($lignes[$publie])->toMatchArray(['reference' => 'INS-000003', 'status' => 'published', 'elements_count' => 0])
        ->and(json_encode($reponse['data']))->not->toContain('Désaccord')
        ->and(array_column(($this->liste)('?status=in_progress')['data'], 'id'))->toBe([$brouillon])
        ->and(array_column(($this->liste)('?status=recorded')['data'], 'id'))->toBe([$enregistre])
        ->and(array_column(($this->liste)('?status=published')['data'], 'id'))->toBe([$publie])
        ->and(array_column(($this->liste)('?status=recorded&view=signed')['data'], 'id'))->toBe([$enregistre])
        ->and(($this->liste)('?status=in_progress')['counts'])->toBe(['all' => 1, 'signed' => 0, 'unsigned' => 1]);

    $this->getJson(R::url($this->org, '/inspections?status=inconnu'))->assertUnprocessable();
});

it('lit un nombre constant de requêtes quel que soit le nombre d\'états et d\'éléments', function (): void {
    $this->withoutMiddleware(ThrottleRequests::class);
    ($this->etat)(['reference' => 'INS-000010'], 1);
    $un = W::requetes(fn () => ($this->liste)());

    foreach (range(11, 18) as $i) {
        ($this->etat)(['reference' => "INS-0000{$i}"], 3);
    }

    expect(W::requetes(fn () => ($this->liste)()))->toBe($un);
});
