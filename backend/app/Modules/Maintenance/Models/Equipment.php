<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Models;

use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $reference
 * @property string $property_id
 * @property string|null $unit_id
 * @property string $name
 * @property string|null $brand
 * @property string|null $model
 * @property string|null $serial_number
 * @property EquipmentCategory $category
 * @property EquipmentStatus $status
 * @property Carbon|null $installed_on
 * @property Carbon|null $warranty_ends_on
 * @property string|null $notes
 * @property string|null $created_by_user_id
 * @property string|null $idempotency_key
 * @property string|null $request_hash
 * @property int $lock_version
 * @property Carbon|null $created_at
 */
final class Equipment extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $table = 'equipment';

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['serial_number', 'notes'];
    }

    /**
     * @return list<string>
     */
    public function auditExcluded(): array
    {
        return ['request_hash'];
    }

    protected function casts(): array
    {
        return [
            'category' => EquipmentCategory::class,
            'status' => EquipmentStatus::class,
            'installed_on' => 'date:Y-m-d',
            'warranty_ends_on' => 'date:Y-m-d',
            'lock_version' => 'integer',
        ];
    }
}
