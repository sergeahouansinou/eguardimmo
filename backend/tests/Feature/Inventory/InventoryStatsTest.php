<?php

declare(strict_types=1);

use Carbon\CarbonImmutable;
use Tests\Feature\Inventory\InventoryContext as S;
use Tests\Feature\Properties\PropertiesContext as C;

beforeEach(function (): void {
    $this->travelTo(CarbonImmutable::parse('2026-12-22 09:00:00', 'UTC'));
    C::semer();
    $this->org = C::organisation();
    $this->actingAs(C::titulaire($this->org));
});

it('rend des statistiques vides pour une organisation sans article', function (): void {
    $this->getJson(S::url($this->org, '/stats'))->assertOk()->assertExactJson(['data' => [
        'total' => 0, 'active' => 0, 'low' => 0, 'value_minor' => 0, 'currency' => 'EUR', 'by_category' => [], 'top_consumed' => [], 'lows' => [],
    ]]);
});

it('calcule totaux, valeur, répartition, articles bas et plus consommés', function (): void {
    $savon = S::creerArticle($this->org, ['name' => 'Savon', 'category' => 'cleaning', 'quantity' => 1, 'min_quantity' => 5]);
    $drap = S::creerArticle($this->org, ['name' => 'Drap', 'category' => 'linen', 'quantity' => 20, 'min_quantity' => 5]);
    $eponge = S::creerArticle($this->org, ['name' => 'Éponge', 'category' => 'cleaning', 'quantity' => 0, 'min_quantity' => 3]);
    S::creerArticle($this->org, ['name' => 'Ancien', 'category' => 'tools', 'quantity' => 0, 'min_quantity' => 9, 'active' => false]);

    foreach ([[$drap, 'out', 7], [$savon, 'loss', 1], [$drap, 'in', 30]] as [$article, $kind, $quantite]) {
        $this->postJson(S::url($this->org, '/movements'), ['item_id' => $article->id, 'kind' => $kind, 'quantity' => $quantite])->assertCreated();
    }
    $this->travel(31)->days();
    $this->postJson(S::url($this->org, '/movements'), ['item_id' => $drap->id, 'kind' => 'out', 'quantity' => 2])->assertCreated();

    $stats = $this->getJson(S::url($this->org, '/stats'))->assertOk()->json('data');

    expect($stats['total'])->toBe(4)
        ->and($stats['active'])->toBe(3)
        ->and($stats['low'])->toBe(2)
        ->and($stats['value_minor'])->toBe((0 + 41 + 0) * 1500)
        ->and($stats['currency'])->toBe('EUR')
        ->and($stats['by_category'])->toBe([['category' => 'cleaning', 'count' => 2], ['category' => 'linen', 'count' => 1]])
        ->and($stats['top_consumed'])->toBe([['item_id' => $drap->id, 'name' => 'Drap', 'quantity' => 2]])
        ->and($stats['lows'])->toBe([
            ['item_id' => $savon->id, 'name' => 'Savon', 'quantity' => 0, 'min_quantity' => 5],
            ['item_id' => $eponge->id, 'name' => 'Éponge', 'quantity' => 0, 'min_quantity' => 3],
        ]);
});

it('ne compte que les sorties et pertes des trente derniers jours dans les plus consommés', function (): void {
    $savon = S::creerArticle($this->org, ['name' => 'Savon', 'quantity' => 50]);
    $drap = S::creerArticle($this->org, ['name' => 'Drap', 'quantity' => 50]);

    foreach ([[$savon, 'out', 4], [$drap, 'out', 6], [$drap, 'transfer', 20], [$savon, 'loss', 3], [$savon, 'in', 9]] as [$article, $kind, $quantite]) {
        $this->postJson(S::url($this->org, '/movements'), ['item_id' => $article->id, 'kind' => $kind, 'quantity' => $quantite])->assertCreated();
    }

    expect($this->getJson(S::url($this->org, '/stats'))->json('data.top_consumed'))->toBe([
        ['item_id' => $savon->id, 'name' => 'Savon', 'quantity' => 7],
        ['item_id' => $drap->id, 'name' => 'Drap', 'quantity' => 6],
    ]);
});

it('isole les statistiques par organisation', function (): void {
    S::creerArticle($this->org, ['quantity' => 1, 'min_quantity' => 5]);
    $autre = C::organisation();
    S::creerArticle($autre, ['quantity' => 1, 'min_quantity' => 5]);
    S::creerArticle($autre, ['quantity' => 1, 'min_quantity' => 5]);

    $this->getJson(S::url($this->org, '/stats'))->assertOk()->assertJsonPath('data.total', 1)->assertJsonPath('data.low', 1);
});
