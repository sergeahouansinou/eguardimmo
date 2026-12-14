<?php

declare(strict_types=1);

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Organizations\Enums\MemberRole;
use App\Modules\Organizations\Models\SavedView;
use App\Shared\Audit\AuditLog;
use Illuminate\Testing\TestResponse;
use Tests\Feature\Documents\DocumentsContext as D;

beforeEach(function (): void {
    $this->org = D::organisation();
    $this->titulaire = D::titulaire($this->org);
    $this->gestionnaire = D::membre($this->org, MemberRole::Manager);
    $this->comptable = D::membre($this->org, MemberRole::Accountant);
    $this->url = "/api/v1/org/{$this->org->id}/saved-views";
});

/**
 * @param  array<string, mixed>  $corps
 */
function enregistrerVue(mixed $test, array $corps = []): TestResponse
{
    return $test->postJson($test->url, [...['screen' => 'baux', 'name' => 'Baux en retard', 'filters' => ['statut' => 'retard']], ...$corps]);
}

/**
 * @return list<string>
 */
function nomsDesVues(mixed $test, string $ecran = 'baux'): array
{
    return array_column($test->getJson("{$test->url}?screen={$ecran}")->assertOk()->json('data'), 'name');
}

it('enregistre, liste, modifie et supprime une vue', function (): void {
    $this->actingAs($this->gestionnaire);
    $filtres = ['statut' => 'retard', 'q' => 'Lyon', 'page_size' => 25, 'archives' => false, 'mandant' => ['a', 'b'], 'fin' => null];

    $cree = enregistrerVue($this, ['filters' => $filtres])->assertCreated()->json('data');

    expect($cree)->toMatchArray(['screen' => 'baux', 'name' => 'Baux en retard', 'filters' => $filtres, 'is_shared' => false, 'can_edit' => true])
        ->and(array_keys($cree))->toBe(['id', 'screen', 'name', 'filters', 'is_shared', 'can_edit']);
    $this->getJson("{$this->url}?screen=baux")->assertOk()->assertJsonPath('data.0.id', $cree['id'])->assertJsonPath('data.0.filters.mandant', ['a', 'b']);
    expect(nomsDesVues($this, 'loyers'))->toBe([]);

    $this->patchJson("{$this->url}/{$cree['id']}", ['name' => 'Retards'])->assertOk()
        ->assertJsonPath('data.name', 'Retards')->assertJsonPath('data.filters.q', 'Lyon');
    $this->patchJson("{$this->url}/{$cree['id']}", ['filters' => []])->assertOk()->assertJsonPath('data.name', 'Retards');
    expect($this->getJson("{$this->url}?screen=baux")->getContent())->toContain('"filters":{}');

    $this->deleteJson("{$this->url}/{$cree['id']}")->assertNoContent();
    expect(nomsDesVues($this))->toBe([]);
});

it('accepte l\'écran en paramètre d\'URL à la création et des filtres vides', function (): void {
    $this->actingAs($this->titulaire);

    $reponse = $this->postJson("{$this->url}?screen=locataires", ['name' => 'Tous', 'filters' => (object) []])->assertCreated();

    expect($reponse->json('data.screen'))->toBe('locataires')->and($reponse->getContent())->toContain('"filters":{}');
});

it('ne montre les vues privées qu\'à leur auteur et les vues partagées à toute l\'équipe', function (): void {
    $this->actingAs($this->gestionnaire);
    $privee = enregistrerVue($this, ['name' => 'Privée'])->json('data.id');
    $partagee = enregistrerVue($this, ['name' => 'Équipe', 'is_shared' => true])->json('data.id');

    D::changerDeCompte($this, $this->comptable);
    $this->getJson("{$this->url}?screen=baux")->assertOk()->assertJsonCount(1, 'data')
        ->assertJsonPath('data.0.id', $partagee)->assertJsonPath('data.0.can_edit', false);
    $this->patchJson("{$this->url}/{$partagee}", ['name' => 'Prise'])->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->deleteJson("{$this->url}/{$partagee}")->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    $this->patchJson("{$this->url}/{$privee}", ['name' => 'Prise'])->assertNotFound()->assertJsonPath('code', 'saved_view_not_found');
    $this->deleteJson("{$this->url}/{$privee}")->assertNotFound()->assertJsonPath('code', 'saved_view_not_found');

    D::changerDeCompte($this, $this->titulaire);
    expect(nomsDesVues($this))->toBe(['Équipe']);
    $this->deleteJson("{$this->url}/{$privee}")->assertNotFound();
    $this->patchJson("{$this->url}/{$partagee}", ['name' => 'Équipe revue'])->assertOk()->assertJsonPath('data.can_edit', true);
    $this->deleteJson("{$this->url}/{$partagee}")->assertNoContent();
});

it('répond 401 sans session et 404 hors organisation, sans rien lire ni écrire d\'une autre organisation', function (): void {
    $this->actingAs($this->titulaire);
    $id = enregistrerVue($this, ['is_shared' => true])->json('data.id');
    auth()->forgetGuards();

    $this->getJson("{$this->url}?screen=baux")->assertUnauthorized();
    enregistrerVue($this)->assertUnauthorized();
    $this->patchJson("{$this->url}/{$id}", ['name' => 'x'])->assertUnauthorized();
    $this->deleteJson("{$this->url}/{$id}")->assertUnauthorized();

    $autre = D::organisation();
    D::changerDeCompte($this, D::titulaire($autre));
    $this->getJson("{$this->url}?screen=baux")->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    enregistrerVue($this)->assertNotFound()->assertJsonPath('code', 'organization_not_found');

    $chezSoi = "/api/v1/org/{$autre->id}/saved-views";
    $this->getJson("{$chezSoi}?screen=baux")->assertOk()->assertJsonCount(0, 'data');
    $this->patchJson("{$chezSoi}/{$id}", ['name' => 'x'])->assertNotFound()->assertJsonPath('code', 'saved_view_not_found');
    $this->deleteJson("{$chezSoi}/{$id}")->assertNotFound()->assertJsonPath('code', 'saved_view_not_found');
    expect(D::dans($this->org, fn (): int => SavedView::query()->count()))->toBe(1);
});

it('refuse un écran inconnu, un nom ou des filtres hors bornes, sans rien persister', function (array $corps, string $champ): void {
    $this->actingAs($this->titulaire);

    enregistrerVue($this, $corps)->assertUnprocessable()->assertJsonValidationErrors($champ);

    expect(D::dans($this->org, fn (): int => SavedView::query()->count()))->toBe(0);
})->with([
    'écran inconnu' => [['screen' => 'inconnu'], 'screen'],
    'nom vide' => [['name' => '   '], 'name'],
    'nom trop long' => [['name' => str_repeat('a', 61)], 'name'],
    'filtres absents en liste' => [['filters' => ['a', 'b']], 'filters'],
    'filtres non tableau' => [['filters' => 'statut'], 'filters'],
    'objet imbriqué' => [['filters' => ['a' => ['b' => 'c']]], 'filters'],
    'liste imbriquée' => [['filters' => ['a' => [['b']]]], 'filters'],
    'décimal' => [['filters' => ['a' => 1.5]], 'filters'],
    'texte trop long' => [['filters' => ['a' => str_repeat('a', 201)]], 'filters'],
    'clé à point' => [['filters' => ['a.b' => 'c']], 'filters'],
    'trop de clés' => [['filters' => array_combine(array_map(fn (int $i): string => "k{$i}", range(1, 21)), range(1, 21))], 'filters'],
    'liste trop longue' => [['filters' => ['a' => range(1, 51)]], 'filters'],
    'filtres trop lourds' => [['filters' => ['a' => array_fill(0, 50, str_repeat('a', 100))]], 'filters'],
    'partage non booléen' => [['is_shared' => 'oui'], 'is_shared'],
]);

it('exige au moins un champ à la modification et un écran à la liste', function (): void {
    $this->actingAs($this->titulaire);
    $id = enregistrerVue($this)->json('data.id');

    $this->patchJson("{$this->url}/{$id}", [])->assertUnprocessable()->assertJsonValidationErrors('name');
    $this->patchJson("{$this->url}/{$id}", ['filters' => null])->assertUnprocessable()->assertJsonValidationErrors('filters');
    $this->getJson($this->url)->assertUnprocessable()->assertJsonValidationErrors('screen');
});

it('refuse un nom déjà pris sur le même écran par le même auteur, et la vingt et unième vue', function (): void {
    $this->actingAs($this->titulaire);
    $premiere = enregistrerVue($this)->assertCreated()->json('data.id');

    enregistrerVue($this)->assertConflict()->assertJsonPath('code', 'saved_view_name_taken');
    enregistrerVue($this, ['screen' => 'loyers'])->assertCreated();
    $seconde = enregistrerVue($this, ['name' => 'Autre'])->assertCreated()->json('data.id');
    $this->patchJson("{$this->url}/{$seconde}", ['name' => 'Baux en retard'])->assertConflict()->assertJsonPath('code', 'saved_view_name_taken');

    foreach (range(3, 20) as $i) {
        enregistrerVue($this, ['name' => "Vue {$i}"])->assertCreated();
    }

    enregistrerVue($this, ['name' => 'De trop'])->assertUnprocessable()->assertJsonPath('code', 'saved_view_limit_reached');
    $this->deleteJson("{$this->url}/{$premiere}")->assertNoContent();
    enregistrerVue($this, ['name' => 'De trop'])->assertCreated();
});

it('journalise sans le nom ni les filtres, et ignore auteur et organisation envoyés par le client', function (): void {
    $this->actingAs($this->gestionnaire);
    $id = enregistrerVue($this, ['user_id' => $this->titulaire->id, 'organization_id' => D::organisation()->id])->assertCreated()->json('data.id');

    $vue = D::dans($this->org, fn (): SavedView => SavedView::query()->findOrFail($id));
    $trace = AuditLog::query()->where('action', 'saved_view.created')->sole();

    expect($vue->user_id)->toBe($this->gestionnaire->id)
        ->and($vue->organization_id)->toBe($this->org->id)
        ->and((string) json_encode($trace->getAttributes()))->not->toContain('retard')->not->toContain('Baux en');
});

it('efface les vues privées d\'un compte supprimé et garde les vues partagées', function (): void {
    $this->actingAs($this->gestionnaire);
    enregistrerVue($this, ['name' => 'Privée']);
    enregistrerVue($this, ['name' => 'Équipe', 'is_shared' => true]);
    auth()->forgetGuards();

    event(new AccountDeleted($this->gestionnaire->id));

    expect(D::dans($this->org, fn (): array => SavedView::query()->pluck('name')->all()))->toBe(['Équipe']);
});
