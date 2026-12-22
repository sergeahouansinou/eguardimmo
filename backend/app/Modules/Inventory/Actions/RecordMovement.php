<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Actions;

use App\Modules\Inventory\Data\NewMovementData;
use App\Modules\Inventory\Enums\ErrorCode;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Models\InventoryMovement;
use App\Modules\Inventory\Support\ItemLinks;
use Illuminate\Support\Facades\DB;

final readonly class RecordMovement
{
    public const int STOCK_MAXIMUM = 1_000_000;

    public function __construct(private ItemLinks $liens) {}

    /**
     * Le stock se lit et s'écrit sous le verrou de la ligne de l'article : deux sorties simultanées ne dépassent jamais le stock.
     */
    public function handle(string $userId, NewMovementData $donnees): InventoryMovement
    {
        $donnees->propertyId === null || $this->liens->place($donnees->propertyId, null);

        return DB::transaction(function () use ($userId, $donnees): InventoryMovement {
            $article = InventoryItem::query()->lockForUpdate()->find($donnees->itemId) ?? throw ErrorCode::ItemNotFound->problem();

            if (! $article->active) {
                throw ErrorCode::ItemInactive->problem();
            }

            $avant = $article->quantity;
            $apres = $donnees->kind === MovementKind::Adjust ? $donnees->quantity : $avant + $donnees->kind->sign() * $donnees->quantity;

            if ($apres < 0) {
                throw ErrorCode::InsufficientStock->problem();
            }

            if ($apres > self::STOCK_MAXIMUM) {
                throw ErrorCode::QuantityTooLarge->problem();
            }

            $article->quantity = $apres;

            if ($donnees->kind === MovementKind::In) {
                $article->last_restock_at = now();
            }

            $article->save();

            return InventoryMovement::query()->create([
                'item_id' => $article->id,
                'kind' => $donnees->kind,
                'quantity' => $apres - $avant,
                'quantity_before' => $avant,
                'quantity_after' => $apres,
                'reason' => $donnees->reason,
                'notes' => $donnees->notes,
                'property_id' => $donnees->propertyId,
                'actor_user_id' => $userId,
            ]);
        });
    }
}
