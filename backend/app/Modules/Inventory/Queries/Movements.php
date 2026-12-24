<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Queries;

use App\Modules\Identity\Models\User;
use App\Modules\Inventory\Data\MovementFilters;
use App\Modules\Inventory\Data\MovementViewData;
use App\Modules\Inventory\Data\PageData;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Models\InventoryMovement;
use App\Modules\Inventory\Support\ItemLabels;
use Illuminate\Database\Eloquent\Builder;

final readonly class Movements
{
    public function __construct(private ItemLabels $libelles) {}

    public function page(MovementFilters $filtres): PageData
    {
        $page = InventoryMovement::query()
            ->when($filtres->kind !== null, fn (Builder $q) => $q->where('kind', $filtres->kind?->value))
            ->when($filtres->itemId !== null, fn (Builder $q) => $q->where('item_id', $filtres->itemId))
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($filtres->perPage, ['*'], 'page', $filtres->page);

        /** @var list<InventoryMovement> $mouvements */
        $mouvements = array_values($page->items());

        return new PageData($this->views($mouvements), [
            'page' => $page->currentPage(), 'per_page' => $page->perPage(), 'total' => $page->total(), 'last_page' => $page->lastPage(),
        ]);
    }

    public function view(InventoryMovement $mouvement): MovementViewData
    {
        return $this->views([$mouvement])[0];
    }

    /**
     * @param  list<InventoryMovement>  $mouvements
     * @return list<MovementViewData>
     */
    public function views(array $mouvements): array
    {
        $articles = InventoryItem::query()->whereIn('id', array_values(array_unique(array_map(fn (InventoryMovement $m): string => $m->item_id, $mouvements))))->get()->keyBy('id');
        $auteurs = User::query()->withTrashed()->whereIn('id', array_values(array_unique(array_map(fn (InventoryMovement $m): string => $m->actor_user_id, $mouvements))))->pluck('name', 'id');
        $biens = $this->libelles->properties(array_map(fn (InventoryMovement $m): ?string => $m->property_id, $mouvements));

        return array_map(function (InventoryMovement $m) use ($articles, $auteurs, $biens): MovementViewData {
            $article = $articles->get($m->item_id);

            return new MovementViewData(
                id: $m->id,
                item: ['id' => $m->item_id, 'name' => $article instanceof InventoryItem ? $article->name : '', 'unit' => $article instanceof InventoryItem ? $article->unit : ''],
                kind: $m->kind,
                quantity: $m->quantity,
                quantityBefore: $m->quantity_before,
                quantityAfter: $m->quantity_after,
                reason: $m->reason,
                notes: $m->notes,
                property: $m->property_id !== null && isset($biens[$m->property_id]) ? ['id' => $m->property_id, 'name' => $biens[$m->property_id]] : null,
                actor: ['id' => $m->actor_user_id, 'name' => (string) ($auteurs[$m->actor_user_id] ?? '')],
                createdAt: $m->created_at,
            );
        }, $mouvements);
    }
}
