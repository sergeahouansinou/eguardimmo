<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Models;

use App\Modules\Inventory\Database\Factories\InventoryMovementFactory;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Policies\InventoryMovementPolicy;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Attributes\UsePolicy;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

/**
 * Immuable : des déclencheurs refusent toute modification et toute suppression. `quantity` est signée (variation du stock).
 *
 * @property string $id
 * @property string $organization_id
 * @property string $item_id
 * @property MovementKind $kind
 * @property int $quantity
 * @property int $quantity_before
 * @property int $quantity_after
 * @property string|null $reason
 * @property string|null $notes
 * @property string|null $property_id
 * @property string $actor_user_id
 * @property CarbonInterface $created_at
 */
#[UseFactory(InventoryMovementFactory::class)]
#[UsePolicy(InventoryMovementPolicy::class)]
final class InventoryMovement extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<InventoryMovementFactory> */
    use HasFactory;

    use HasUuids;

    public const UPDATED_AT = null;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'kind' => MovementKind::class,
            'quantity' => 'integer',
            'quantity_before' => 'integer',
            'quantity_after' => 'integer',
        ];
    }
}
