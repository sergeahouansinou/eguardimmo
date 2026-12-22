<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Actions;

use App\Modules\Inventory\Data\NewItemData;
use App\Modules\Inventory\Data\NewMovementData;
use App\Modules\Inventory\Enums\ErrorCode;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\ItemLinks;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Database\ContinuousCounter;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Money\Money;

final readonly class CreateItem
{
    public function __construct(
        private ItemLinks $liens,
        private RecordMovement $mouvement,
        private OrganizationDirectory $organisation,
        private ContinuousCounter $compteur,
        private CurrentOrganization $contexte,
    ) {}

    public function handle(string $userId, NewItemData $donnees): InventoryItem
    {
        if ($donnees->maxQuantity !== null && $donnees->maxQuantity < $donnees->minQuantity) {
            throw ErrorCode::RangeInvalid->problem();
        }

        $donnees->supplierId === null || $this->liens->supplier($donnees->supplierId);
        $lieu = $this->liens->place($donnees->propertyId, $donnees->unitId);
        $devise = $this->organisation->currency();

        return DB::transaction(function () use ($userId, $donnees, $lieu, $devise): InventoryItem {
            $numero = $this->compteur->next('inventory_item_sequences', ['organization_id' => $this->contexte->id()]);

            $article = new InventoryItem([
                'reference' => sprintf('ART-%04d', $numero),
                'name' => $donnees->name,
                'category' => $donnees->category,
                'unit' => $donnees->unit,
                'quantity' => 0,
                'min_quantity' => $donnees->minQuantity,
                'max_quantity' => $donnees->maxQuantity,
                'unit_cost_minor' => new Money($donnees->unitCostMinor, $devise),
                'supplier_party_id' => $donnees->supplierId,
                'property_id' => $lieu['property_id'],
                'unit_id' => $lieu['unit_id'],
                'location' => $donnees->location,
                'barcode' => $donnees->barcode,
                'notes' => $donnees->notes,
                'active' => true,
                'created_by_user_id' => $userId,
            ]);
            $article->save();

            if ($donnees->quantity > 0) {
                $this->mouvement->handle($userId, new NewMovementData($article->id, MovementKind::In, $donnees->quantity, null, 'Stock initial', null));
            }

            return $article->refresh();
        });
    }
}
