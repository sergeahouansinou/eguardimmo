<?php

declare(strict_types=1);

use Carbon\CarbonImmutable;
use Tests\Feature\Incidents\IncidentsContext as I;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-11-20 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->site = C::site($this->org);
    $this->lotA = C::lot($this->org, $this->site, 'apartment', ['reference' => 'Appt B12']);
    $this->lotB = C::lot($this->org, $this->site, 'apartment', ['reference' => 'Cave 3']);
    $this->actingAs(C::titulaire($this->org));

    $this->a = I::creer($this->org, ['unit_id' => $this->lotA->id, 'status' => 'pending', 'priority' => 'high', 'description' => 'Fuite d\'eau', 'zone' => 'Cuisine', 'element' => 'Évier']);
    $this->b = I::creer($this->org, ['unit_id' => $this->lotA->id, 'status' => 'in_progress', 'priority' => 'low', 'description' => 'Peinture écaillée', 'zone' => 'Salon', 'element' => 'Mur']);
    $this->c = I::creer($this->org, ['unit_id' => $this->lotB->id, 'status' => 'resolved', 'resolved_on' => '2026-11-10', 'priority' => 'high', 'description' => 'Serrure bloquée', 'zone' => 'Entrée', 'element' => 'Porte']);
    $this->d = I::creer($this->org, ['unit_id' => $this->lotB->id, 'status' => 'ignored', 'priority' => 'medium', 'description' => 'Rayure parquet', 'zone' => 'Chambre', 'element' => 'Parquet']);
    $this->e = I::creer($this->org, ['unit_id' => $this->lotB->id, 'status' => 'cancelled', 'priority' => 'medium', 'description' => 'Doublon', 'zone' => 'Chambre', 'element' => 'Fenêtre']);
});

function idsDesIncidents(array $reponse): array
{
    return array_column($reponse['data'], 'id');
}

it('liste les incidents de l\'organisation par id décroissant avec les compteurs par statut', function (): void {
    $autre = C::organisation();
    I::creer($autre, ['unit_id' => C::lot($autre, C::site($autre))->id]);

    $reponse = $this->getJson(I::url($this->org))->assertOk()
        ->assertJsonPath('meta.has_more', false)
        ->assertJsonPath('meta.next_cursor', null)
        ->assertJsonPath('meta.counts', ['pending' => 1, 'in_progress' => 1, 'resolved' => 1, 'ignored' => 1, 'cancelled' => 1, 'total' => 5]);

    $attendu = collect([$this->a, $this->b, $this->c, $this->d, $this->e])->pluck('id')->sortDesc()->values()->all();
    expect(idsDesIncidents($reponse->json()))->toBe($attendu);
    $ligne = collect($reponse->json('data'))->firstWhere('id', $this->c->id);
    expect($ligne)->toMatchArray(['status' => 'resolved', 'priority' => 'high', 'zone' => 'Entrée', 'element' => 'Porte', 'resolved_on' => '2026-11-10', 'unit_id' => $this->lotB->id, 'task_count' => 0, 'lock_version' => 1])
        ->and($ligne['unit']['reference'])->toBe('Cave 3');
});

it('filtre par statut sans changer les compteurs', function (): void {
    $reponse = $this->getJson(I::url($this->org, '?status=in_progress'))->assertOk()
        ->assertJsonPath('meta.counts.total', 5)
        ->assertJsonPath('meta.counts.pending', 1);

    expect(idsDesIncidents($reponse->json()))->toBe([$this->b->id]);
});

it('filtre par priorité : les compteurs suivent la priorité', function (): void {
    $reponse = $this->getJson(I::url($this->org, '?priority=high'))->assertOk()
        ->assertJsonPath('meta.counts', ['pending' => 1, 'in_progress' => 0, 'resolved' => 1, 'ignored' => 0, 'cancelled' => 0, 'total' => 2]);

    expect(idsDesIncidents($reponse->json()))->toEqualCanonicalizing([$this->a->id, $this->c->id]);
});

it('filtre par lot', function (): void {
    $reponse = $this->getJson(I::url($this->org, "?unit_id={$this->lotA->id}&status=pending"))->assertOk()->assertJsonPath('meta.counts.total', 2);

    expect(idsDesIncidents($reponse->json()))->toBe([$this->a->id]);
});

it('cherche dans la description, la zone, l\'élément et la référence du lot, sans tenir compte de la casse ni des accents', function (string $terme, array $attendus): void {
    $reponse = $this->getJson(I::url($this->org, '?search='.urlencode($terme)))->assertOk();

    expect(idsDesIncidents($reponse->json()))->toEqualCanonicalizing(array_map(fn (string $nom): string => $this->{$nom}->id, $attendus));
    expect($reponse->json('meta.counts.total'))->toBe(count($attendus));
})->with([
    'description' => ['FUITE', ['a']],
    'zone' => ['salon', ['b']],
    'élément' => ['parquet', ['d']],
    'référence du lot' => ['cave', ['c', 'd', 'e']],
    'autre lot' => ['b12', ['a', 'b']],
    'rien' => ['introuvable', []],
]);

it('combine recherche et statut : les compteurs ignorent le statut', function (): void {
    $reponse = $this->getJson(I::url($this->org, '?search=cave&status=resolved'))->assertOk()
        ->assertJsonPath('meta.counts', ['pending' => 0, 'in_progress' => 0, 'resolved' => 1, 'ignored' => 1, 'cancelled' => 1, 'total' => 3]);

    expect(idsDesIncidents($reponse->json()))->toBe([$this->c->id]);
});

it('exclut les incidents supprimés de la liste et des compteurs', function (): void {
    $this->deleteJson(I::url($this->org, "/{$this->a->id}"))->assertNoContent();

    $reponse = $this->getJson(I::url($this->org))->assertOk()->assertJsonPath('meta.counts.pending', 0)->assertJsonPath('meta.counts.total', 4);

    expect(idsDesIncidents($reponse->json()))->not->toContain($this->a->id);
});

it('pagine par curseur sans doublon ni oubli', function (): void {
    $premiere = $this->getJson(I::url($this->org, '?per_page=2'))->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('meta.has_more', true)->assertJsonPath('meta.counts.total', 5);
    $curseur = $premiere->json('meta.next_cursor');
    expect($curseur)->toBeString();

    $deuxieme = $this->getJson(I::url($this->org, '?per_page=2&cursor='.urlencode($curseur)))->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('meta.has_more', true);
    $troisieme = $this->getJson(I::url($this->org, '?per_page=2&cursor='.urlencode($deuxieme->json('meta.next_cursor'))))->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('meta.has_more', false)->assertJsonPath('meta.next_cursor', null);

    $tous = [...idsDesIncidents($premiere->json()), ...idsDesIncidents($deuxieme->json()), ...idsDesIncidents($troisieme->json())];
    expect($tous)->toBe(collect([$this->a, $this->b, $this->c, $this->d, $this->e])->pluck('id')->sortDesc()->values()->all());
});

it('valide les filtres et le curseur', function (string $requete, string $champ): void {
    $this->getJson(I::url($this->org, "?{$requete}"))->assertUnprocessable()->assertJsonValidationErrors($champ);
})->with([
    'statut' => ['status=ouvert', 'status'],
    'priorité' => ['priority=urgent', 'priority'],
    'lot' => ['unit_id=abc', 'unit_id'],
    'recherche trop longue' => ['search='.str_repeat('a', 81), 'search'],
    'par page nul' => ['per_page=0', 'per_page'],
    'par page trop grand' => ['per_page=101', 'per_page'],
    'curseur invalide' => ['cursor=zzz', 'cursor'],
]);
