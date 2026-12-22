<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Actions;

use App\Modules\Inventory\Data\ItemChangesData;
use App\Modules\Inventory\Enums\ErrorCode;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\ItemLinks;
use Illuminate\Support\Facades\DB;
use Money\Money;

final readonly class UpdateItem
{
    private const array COLONNES = ['name', 'category', 'unit', 'min_quantity', 'max_quantity', 'location', 'barcode', 'notes', 'active'];

    public function __construct(private ItemLinks $liens) {}

    /**
     * Ne touche jamais au stock : seuls les mouvements le font.
     */
    public function handle(string $id, ItemChangesData $changements): InventoryItem
    {
        return DB::transaction(function () use ($id, $changements): InventoryItem {
            $article = InventoryItem::query()->lockForUpdate()->find($id) ?? throw ErrorCode::ItemNotFound->problem();
            $champs = $changements->fields;
            $valeur = fn (string $cle, mixed $actuelle): mixed => array_key_exists($cle, $champs) ? $champs[$cle] : $actuelle;

            $minimum = (int) $valeur('min_quantity', $article->min_quantity);
            $maximum = $valeur('max_quantity', $article->max_quantity);

            if ($maximum !== null && (int) $maximum < $minimum) {
                throw ErrorCode::RangeInvalid->problem();
            }

            $attributs = array_intersect_key($champs, array_flip(self::COLONNES));

            if (isset($champs['supplier_id'])) {
                $this->liens->supplier((string) $champs['supplier_id']);
            }

            if (array_key_exists('supplier_id', $champs)) {
                $attributs['supplier_party_id'] = $champs['supplier_id'];
            }

            if (array_key_exists('property_id', $champs) || array_key_exists('unit_id', $champs)) {
                $propertyId = $valeur('property_id', $article->property_id);
                $unitId = $valeur('unit_id', $article->unit_id);
                $attributs = [...$attributs, ...$this->liens->place(is_string($propertyId) ? $propertyId : null, is_string($unitId) ? $unitId : null)];
            }

            if (array_key_exists('unit_cost_minor', $champs)) {
                $attributs['unit_cost_minor'] = new Money((int) $champs['unit_cost_minor'], $article->unit_cost_minor->getCurrency());
            }

            $article->fill($attributs)->save();

            return $article->refresh();
        });
    }
}
