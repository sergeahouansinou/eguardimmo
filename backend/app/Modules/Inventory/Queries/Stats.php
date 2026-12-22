<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Queries;

use App\Modules\Inventory\Data\StatsData;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Models\InventoryMovement;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Expression;

/**
 * Indicateurs du stock. « Bas » et la valeur ne comptent que les articles actifs ; les plus consommés portent sur les
 * sorties et pertes des trente derniers jours.
 */
final readonly class Stats
{
    public const int JOURS_CONSOMMATION = 30;

    public const int LIMITE = 5;

    public function __construct(private OrganizationDirectory $organisation) {}

    public function get(): StatsData
    {
        $actifs = fn () => InventoryItem::query()->where('active', true);

        $parCategorie = $actifs()->selectRaw('category, count(*) as total')->groupBy('category')->orderByDesc('total')->orderBy('category')->get();
        $consommes = InventoryMovement::query()
            ->selectRaw('item_id, -sum(quantity) as consomme')
            ->whereIn('kind', [MovementKind::Out->value, MovementKind::Loss->value])
            ->where('created_at', '>=', CarbonImmutable::now()->subDays(self::JOURS_CONSOMMATION))
            ->groupBy('item_id')
            ->orderByDesc('consomme')
            ->orderBy('item_id')
            ->limit(self::LIMITE)
            ->get();
        $noms = InventoryItem::query()->whereIn('id', $consommes->pluck('item_id'))->pluck('name', 'id');
        $bas = $actifs()->whereColumn('quantity', '<', 'min_quantity');

        return new StatsData(
            total: InventoryItem::query()->count(),
            active: $actifs()->count(),
            low: (clone $bas)->count(),
            valueMinor: (int) $actifs()->sum(new Expression('quantity * unit_cost_minor')),
            currency: $this->organisation->currency()->getCode(),
            byCategory: array_values($parCategorie->map(fn (InventoryItem $c): array => ['category' => $c->category->value, 'count' => (int) $c->getAttribute('total')])->all()),
            topConsumed: array_values($consommes->map(fn (InventoryMovement $m): array => ['item_id' => $m->item_id, 'name' => (string) ($noms[$m->item_id] ?? ''), 'quantity' => (int) $m->getAttribute('consomme')])->all()),
            lows: array_values((clone $bas)->orderByRaw('min_quantity - quantity desc')->orderBy('name')->limit(10)->get()
                ->map(fn (InventoryItem $a): array => ['item_id' => $a->id, 'name' => $a->name, 'quantity' => $a->quantity, 'min_quantity' => $a->min_quantity])->all()),
        );
    }
}
