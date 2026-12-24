<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Queries;

use App\Modules\Inventory\Data\ItemFilters;
use App\Modules\Inventory\Data\ItemViewData;
use App\Modules\Inventory\Data\PageData;
use App\Modules\Inventory\Enums\ErrorCode;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\ItemLabels;
use App\Shared\Database\LikePattern;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Str;

final readonly class Items
{
    public function __construct(private ItemLabels $libelles) {}

    public function get(string $id): InventoryItem
    {
        return (Str::isUuid($id) ? InventoryItem::query()->find($id) : null) ?? throw ErrorCode::ItemNotFound->problem();
    }

    public function view(InventoryItem $article): ItemViewData
    {
        return $this->views([$article])[0];
    }

    public function page(ItemFilters $filtres): PageData
    {
        $page = InventoryItem::query()
            ->when($filtres->search !== null, function (Builder $q) use ($filtres): void {
                $motif = LikePattern::contains((string) $filtres->search);
                $q->where(function (Builder $q) use ($motif): void {
                    foreach (['name', 'reference', 'barcode', 'location'] as $colonne) {
                        $q->orWhereRaw("lower({$colonne}) like ? escape '!'", [$motif]);
                    }
                });
            })
            ->when($filtres->category !== null, fn (Builder $q) => $q->where('category', $filtres->category?->value))
            ->when($filtres->low, fn (Builder $q) => $q->whereColumn('quantity', '<', 'min_quantity'))
            ->when($filtres->active !== null, fn (Builder $q) => $q->where('active', $filtres->active))
            ->orderBy('name')
            ->orderBy('id')
            ->paginate($filtres->perPage, ['*'], 'page', $filtres->page);

        /** @var list<InventoryItem> $articles */
        $articles = array_values($page->items());

        return new PageData($this->views($articles), [
            'page' => $page->currentPage(), 'per_page' => $page->perPage(), 'total' => $page->total(), 'last_page' => $page->lastPage(),
        ]);
    }

    /**
     * @param  list<InventoryItem>  $articles
     * @return list<ItemViewData>
     */
    public function views(array $articles): array
    {
        $noms = $this->libelles->of($articles);

        return array_map(function (InventoryItem $a) use ($noms): ItemViewData {
            $nomDe = fn (?string $id, string $type): ?array => $id === null || ! isset($noms[$type][$id]) ? null : ['id' => $id, 'name' => $noms[$type][$id]];

            return new ItemViewData(
                id: $a->id,
                reference: $a->reference,
                name: $a->name,
                category: $a->category,
                unit: $a->unit,
                quantity: $a->quantity,
                minQuantity: $a->min_quantity,
                maxQuantity: $a->max_quantity,
                unitCostMinor: (int) $a->unit_cost_minor->getAmount(),
                currency: $a->currency,
                valueMinor: (int) $a->unit_cost_minor->multiply($a->quantity)->getAmount(),
                supplier: $nomDe($a->supplier_party_id, 'suppliers'),
                property: $nomDe($a->property_id, 'properties'),
                unitRef: $nomDe($a->unit_id, 'units'),
                location: $a->location,
                barcode: $a->barcode,
                notes: $a->notes,
                active: $a->active,
                low: $a->quantity < $a->min_quantity,
                lastRestockAt: $a->last_restock_at,
                createdAt: $a->created_at,
            );
        }, $articles);
    }
}
