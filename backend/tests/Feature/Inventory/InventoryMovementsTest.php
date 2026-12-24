<?php

declare(strict_types=1);

use App\Modules\Inventory\Models\InventoryMovement;
use App\Shared\Audit\AuditLog;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\DB;
use Tests\Feature\Inventory\InventoryContext as S;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->titulaire = C::titulaire($this->org);
    $this->article = S::creerArticle($this->org, ['quantity' => 10]);
    $this->actingAs($this->titulaire);
});

function mouvement(string $kind, int|float $quantite, array $corps = []): array
{
    return ['item_id' => test()->article->id, 'kind' => $kind, 'quantity' => $quantite, ...$corps];
}

function stockDe(): int
{
    return S::enBase(test()->org, test()->article->id)->quantity;
}

it('enregistre chaque type de mouvement avec le bon signe et le stock avant et après', function (): void {
    $url = S::url($this->org, '/movements');
    $attendus = [
        ['in', 5, 5, 10, 15],
        ['return', 2, 2, 15, 17],
        ['out', 4, -4, 17, 13],
        ['transfer', 3, -3, 13, 10],
        ['loss', 1, -1, 10, 9],
        ['adjust', 25, 16, 9, 25],
        ['adjust', 0, -25, 25, 0],
    ];

    foreach ($attendus as [$kind, $quantite, $signee, $avant, $apres]) {
        $this->postJson($url, mouvement($kind, $quantite, ['reason' => 'Test '.$kind, 'notes' => 'Note']))
            ->assertCreated()
            ->assertJsonPath('data.kind', $kind)
            ->assertJsonPath('data.quantity', $signee)
            ->assertJsonPath('data.quantity_before', $avant)
            ->assertJsonPath('data.quantity_after', $apres)
            ->assertJsonPath('data.reason', 'Test '.$kind)
            ->assertJsonPath('data.notes', 'Note')
            ->assertJsonPath('data.item.id', $this->article->id)
            ->assertJsonPath('data.item.unit', 'pièce')
            ->assertJsonPath('data.actor.id', $this->titulaire->id)
            ->assertJsonPath('data.property', null);
        expect(stockDe())->toBe($apres);
    }
});

it('date le dernier réapprovisionnement sur les seules entrées', function (): void {
    $url = S::url($this->org, '/movements');
    expect(S::enBase($this->org, $this->article->id)->last_restock_at)->toBeNull();

    $this->postJson($url, mouvement('out', 1))->assertCreated();
    expect(S::enBase($this->org, $this->article->id)->last_restock_at)->toBeNull();

    $this->postJson($url, mouvement('in', 1))->assertCreated();
    expect(S::enBase($this->org, $this->article->id)->last_restock_at?->toIso8601String())->toBe('2026-12-22T09:00:00+00:00');
});

it('refuse une sortie, une perte ou un transfert supérieur au stock sans rien modifier', function (): void {
    $url = S::url($this->org, '/movements');

    foreach (['out', 'loss', 'transfer'] as $kind) {
        $this->postJson($url, mouvement($kind, 11))->assertUnprocessable()->assertJsonPath('code', 'insufficient_stock');
    }
    $this->postJson($url, mouvement('out', 10))->assertCreated()->assertJsonPath('data.quantity_after', 0);
    $this->postJson($url, mouvement('out', 1))->assertUnprocessable()->assertJsonPath('code', 'insufficient_stock');

    expect(stockDe())->toBe(0)->and(InventoryMovement::query()->count())->toBe(1);
});

it('refuse la seconde de deux sorties qui dépassent ensemble le stock', function (): void {
    $url = S::url($this->org, '/movements');

    $this->postJson($url, mouvement('out', 6))->assertCreated();
    $this->postJson($url, mouvement('out', 6))->assertUnprocessable()->assertJsonPath('code', 'insufficient_stock');

    expect(stockDe())->toBe(4);
    $mouvements = $this->getJson(S::url($this->org, "/items/{$this->article->id}/movements"))->json('data');
    expect($mouvements)->toHaveCount(1)->and($mouvements[0]['quantity_after'])->toBe(4);
});

it('valide le mouvement en liste blanche', function (): void {
    $url = S::url($this->org, '/movements');

    $this->postJson($url, [])->assertUnprocessable()->assertJsonValidationErrors(['item_id', 'kind', 'quantity']);
    $this->postJson($url, mouvement('rebut', 1))->assertUnprocessable()->assertJsonValidationErrors(['kind']);
    $this->postJson($url, mouvement('in', 0))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, mouvement('in', -3))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, mouvement('in', 2.5))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, mouvement('adjust', -1))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, mouvement('in', 1, ['reason' => str_repeat('a', 161)]))->assertUnprocessable()->assertJsonValidationErrors(['reason']);
    $this->postJson($url, mouvement('in', 1, ['notes' => str_repeat('a', 1001)]))->assertUnprocessable()->assertJsonValidationErrors(['notes']);
    $this->postJson($url, mouvement('in', 1, ['item_id' => 'x']))->assertUnprocessable()->assertJsonValidationErrors(['item_id']);
    $this->postJson($url, mouvement('in', 1_000_000))->assertUnprocessable()->assertJsonPath('code', 'inventory_quantity_too_large');
    $this->postJson($url, mouvement('in', 1_000_001))->assertUnprocessable()->assertJsonValidationErrors(['quantity']);
    $this->postJson($url, mouvement('in', 1, ['item_id' => '0199f5d2-0000-7000-8000-000000000001']))->assertNotFound()->assertJsonPath('code', 'inventory_item_not_found');

    expect(stockDe())->toBe(10)->and(InventoryMovement::query()->count())->toBe(0);
});

it('ignore l\'acteur, l\'organisation et les soldes fournis par le client', function (): void {
    $autre = C::organisation();

    $this->postJson(S::url($this->org, '/movements'), mouvement('in', 2, ['actor_user_id' => C::titulaire($autre)->id, 'organization_id' => $autre->id, 'quantity_before' => 500, 'quantity_after' => 900]))
        ->assertCreated()
        ->assertJsonPath('data.actor.id', $this->titulaire->id)
        ->assertJsonPath('data.quantity_before', 10)
        ->assertJsonPath('data.quantity_after', 12);
    expect(C::dans($this->org, fn () => InventoryMovement::query()->count()))->toBe(1);
});

it('refuse un mouvement sur un article désactivé', function (): void {
    $this->patchJson(S::url($this->org, "/items/{$this->article->id}"), ['active' => false])->assertOk();

    $this->postJson(S::url($this->org, '/movements'), mouvement('in', 1))->assertConflict()->assertJsonPath('code', 'inventory_item_inactive');

    $this->patchJson(S::url($this->org, "/items/{$this->article->id}"), ['active' => true])->assertOk();
    $this->postJson(S::url($this->org, '/movements'), mouvement('in', 1))->assertCreated();
});

it('rattache le mouvement à un bien de l\'organisation seulement', function (): void {
    $site = C::site($this->org);
    $etranger = C::site(C::organisation());
    $url = S::url($this->org, '/movements');

    $this->postJson($url, mouvement('out', 1, ['property_id' => $site->id]))->assertCreated()->assertJsonPath('data.property.id', $site->id)->assertJsonPath('data.property.name', $site->name);
    $this->postJson($url, mouvement('out', 1, ['property_id' => $etranger->id]))->assertUnprocessable()->assertJsonPath('code', 'inventory_link_invalid');
    expect(stockDe())->toBe(9);
});

it('garde des mouvements immuables et les journalise avec leur auteur', function (): void {
    $id = $this->postJson(S::url($this->org, '/movements'), mouvement('out', 3))->assertCreated()->json('data.id');

    expect(fn () => DB::table('inventory_movements')->where('id', $id)->update(['quantity' => 99]))->toThrow(Exception::class)
        ->and(fn () => DB::table('inventory_movements')->where('id', $id)->delete())->toThrow(Exception::class);
    expect(DB::table('inventory_movements')->where('id', $id)->value('quantity'))->toBe(-3);

    $journal = AuditLog::query()->where('subject_id', $id)->first();
    expect($journal)->not->toBeNull()
        ->and($journal?->actor_user_id)->toBe($this->titulaire->id)
        ->and($journal?->organization_id)->toBe($this->org->id);
});

it('liste le journal des mouvements, filtré par type et par article, du plus récent au plus ancien', function (): void {
    $autreArticle = S::creerArticle($this->org, ['name' => 'Papier', 'quantity' => 5]);
    $url = S::url($this->org, '/movements');

    $this->postJson($url, mouvement('out', 1))->assertCreated();
    $this->travel(1)->minutes();
    $this->postJson($url, mouvement('in', 4))->assertCreated();
    $this->travel(1)->minutes();
    $this->postJson($url, ['item_id' => $autreArticle->id, 'kind' => 'loss', 'quantity' => 2])->assertCreated();

    $kinds = fn (string $requete): array => array_column($this->getJson($url.$requete)->assertOk()->json('data'), 'kind');

    expect($kinds(''))->toBe(['loss', 'in', 'out'])
        ->and($kinds('?kind=in'))->toBe(['in'])
        ->and($kinds("?item={$autreArticle->id}"))->toBe(['loss'])
        ->and($kinds("?item={$this->article->id}&kind=out"))->toBe(['out']);

    $page = $this->getJson($url.'?per_page=2&page=2')->assertOk();
    expect(array_column($page->json('data'), 'kind'))->toBe(['out'])
        ->and($page->json('meta'))->toBe(['page' => 2, 'per_page' => 2, 'total' => 3, 'last_page' => 2]);

    $deArticle = $this->getJson(S::url($this->org, "/items/{$this->article->id}/movements"))->assertOk()->json('data');
    expect(array_column($deArticle, 'kind'))->toBe(['in', 'out'])
        ->and($deArticle[0]['item']['name'])->toBe($this->article->name);

    $this->getJson($url.'?kind=rebut')->assertUnprocessable()->assertJsonValidationErrors(['kind']);
    $this->getJson($url.'?item=x')->assertUnprocessable()->assertJsonValidationErrors(['item']);
});
