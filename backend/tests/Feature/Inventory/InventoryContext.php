<?php

declare(strict_types=1);

namespace Tests\Feature\Inventory;

use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Organizations\Models\Organization;
use Tests\Feature\Properties\PropertiesContext as C;

final class InventoryContext
{
    public static function url(Organization $organisation, string $chemin = ''): string
    {
        return C::url($organisation, "/inventory{$chemin}");
    }

    /**
     * @param  array<string, mixed>  $corps
     * @return array<string, mixed>
     */
    public static function article(array $corps = []): array
    {
        return ['name' => 'Savon liquide', 'category' => 'cleaning', 'unit' => 'bidon', ...$corps];
    }

    /**
     * @param  array<string, mixed>  $attributs
     */
    public static function creerArticle(Organization $organisation, array $attributs = []): InventoryItem
    {
        return C::dans($organisation, fn (): InventoryItem => InventoryItem::factory()->create($attributs));
    }

    public static function enBase(Organization $organisation, string $id): InventoryItem
    {
        return C::dans($organisation, fn (): InventoryItem => InventoryItem::query()->findOrFail($id));
    }
}
