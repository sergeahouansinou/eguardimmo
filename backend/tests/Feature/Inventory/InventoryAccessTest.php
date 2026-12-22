<?php

declare(strict_types=1);

use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Models\InventoryMovement;
use App\Modules\Organizations\Enums\MemberRole;
use Illuminate\Support\Facades\Gate;
use Tests\Feature\Inventory\InventoryContext as S;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->article = S::creerArticle($this->org);
    $this->actingAs($this->titulaire);
});

/**
 * @return list<array{string, string, array<string, mixed>}>
 */
function ecrituresStock(string $itemId, mixed $org): array
{
    return [
        ['post', S::url($org, '/items'), S::article()],
        ['patch', S::url($org, "/items/{$itemId}"), ['name' => 'Autre']],
        ['post', S::url($org, '/movements'), ['item_id' => $itemId, 'kind' => 'in', 'quantity' => 1]],
    ];
}

/**
 * @return list<string>
 */
function lecturesStock(string $itemId, mixed $org): array
{
    return [
        S::url($org, '/items'),
        S::url($org, "/items/{$itemId}"),
        S::url($org, "/items/{$itemId}/movements"),
        S::url($org, '/movements'),
        S::url($org, '/stats'),
    ];
}

it('refuse toute route sans jeton', function (): void {
    auth()->forgetGuards();

    foreach (lecturesStock($this->article->id, $this->org) as $url) {
        $this->getJson($url)->assertUnauthorized();
    }
    foreach (ecrituresStock($this->article->id, $this->org) as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertUnauthorized();
    }
});

it('laisse lire le comptable mais lui refuse toute écriture', function (): void {
    C::changerDeCompte($this, C::membre($this->org, MemberRole::Accountant));

    foreach (lecturesStock($this->article->id, $this->org) as $url) {
        $this->getJson($url)->assertOk();
    }
    foreach (ecrituresStock($this->article->id, $this->org) as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertForbidden()->assertJsonPath('code', 'role_forbidden');
    }
    expect(S::enBase($this->org, $this->article->id)->quantity)->toBe(10);
});

it('autorise l\'écriture à owner, admin et manager', function (): void {
    foreach ([MemberRole::Admin, MemberRole::Manager] as $role) {
        C::changerDeCompte($this, C::membre($this->org, $role));
        $this->postJson(S::url($this->org, '/movements'), ['item_id' => $this->article->id, 'kind' => 'in', 'quantity' => 1])->assertCreated();
        $this->patchJson(S::url($this->org, "/items/{$this->article->id}"), ['notes' => $role->value])->assertOk();
    }
});

it('répond 404 à un compte qui n\'est pas membre de l\'organisation', function (): void {
    C::changerDeCompte($this, C::titulaire(C::organisation()));

    foreach (lecturesStock($this->article->id, $this->org) as $url) {
        $this->getJson($url)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
    foreach (ecrituresStock($this->article->id, $this->org) as [$methode, $url, $corps]) {
        $this->json($methode, $url, $corps)->assertNotFound()->assertJsonPath('code', 'organization_not_found');
    }
});

it('ne laisse jamais lire ni modifier l\'article d\'une autre organisation', function (): void {
    $autre = C::organisation();
    $etranger = S::creerArticle($autre, ['name' => 'Secret']);

    $this->getJson(S::url($this->org, "/items/{$etranger->id}"))->assertNotFound()->assertJsonPath('code', 'inventory_item_not_found');
    $this->getJson(S::url($this->org, "/items/{$etranger->id}/movements"))->assertNotFound()->assertJsonPath('code', 'inventory_item_not_found');
    $this->patchJson(S::url($this->org, "/items/{$etranger->id}"), ['name' => 'Pirate'])->assertNotFound()->assertJsonPath('code', 'inventory_item_not_found');
    $this->postJson(S::url($this->org, '/movements'), ['item_id' => $etranger->id, 'kind' => 'in', 'quantity' => 5])->assertNotFound()->assertJsonPath('code', 'inventory_item_not_found');
    $this->getJson(S::url($this->org, '/movements?item='.$etranger->id))->assertOk()->assertJsonPath('data', []);
    $this->getJson(S::url($this->org, '/items/pas-un-uuid'))->assertNotFound();

    $noms = array_column($this->getJson(S::url($this->org, '/items'))->assertOk()->json('data'), 'name');
    expect($noms)->not->toContain('Secret');

    $enBase = S::enBase($autre, $etranger->id);
    expect($enBase->name)->toBe('Secret')->and($enBase->quantity)->toBe(10);
});

it('applique les policies selon le rôle du membre dans l\'organisation courante', function (): void {
    $comptable = C::membre($this->org, MemberRole::Accountant);
    $gestionnaire = C::membre($this->org, MemberRole::Manager);

    C::dans($this->org, function () use ($comptable, $gestionnaire): void {
        foreach ([InventoryItem::class, InventoryMovement::class] as $modele) {
            expect(Gate::forUser($comptable)->allows('viewAny', $modele))->toBeTrue()
                ->and(Gate::forUser($comptable)->allows('create', $modele))->toBeFalse()
                ->and(Gate::forUser($gestionnaire)->allows('create', $modele))->toBeTrue();
        }
        expect(Gate::forUser($comptable)->allows('update', $this->article))->toBeFalse()
            ->and(Gate::forUser($gestionnaire)->allows('update', $this->article))->toBeTrue();
    });
});
