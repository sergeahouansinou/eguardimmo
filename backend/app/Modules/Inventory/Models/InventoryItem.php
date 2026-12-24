<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Models;

use App\Modules\Inventory\Database\Factories\InventoryItemFactory;
use App\Modules\Inventory\Enums\ItemCategory;
use App\Modules\Inventory\Policies\InventoryItemPolicy;
use App\Shared\Audit\Auditable;
use App\Shared\Money\MoneyCast;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Attributes\UsePolicy;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Money\Money;

/**
 * Le stock (`quantity`) ne change que par un mouvement : jamais par une modification de l'article.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $reference
 * @property string $name
 * @property ItemCategory $category
 * @property string $unit
 * @property int $quantity
 * @property int $min_quantity
 * @property int|null $max_quantity
 * @property Money $unit_cost_minor
 * @property string $currency
 * @property string|null $supplier_party_id
 * @property string|null $property_id
 * @property string|null $unit_id
 * @property string|null $location
 * @property string|null $barcode
 * @property string|null $notes
 * @property bool $active
 * @property CarbonInterface|null $last_restock_at
 * @property string $created_by_user_id
 * @property CarbonInterface $created_at
 */
#[UseFactory(InventoryItemFactory::class)]
#[UsePolicy(InventoryItemPolicy::class)]
final class InventoryItem extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<InventoryItemFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'category' => ItemCategory::class,
            'quantity' => 'integer',
            'min_quantity' => 'integer',
            'max_quantity' => 'integer',
            'unit_cost_minor' => MoneyCast::class.':currency',
            'active' => 'boolean',
            'last_restock_at' => 'datetime',
        ];
    }
}
