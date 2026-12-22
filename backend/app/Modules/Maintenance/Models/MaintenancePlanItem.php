<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Models;

use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $maintenance_plan_id
 * @property int $position
 * @property string $label
 */
final class MaintenancePlanItem extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return ['position' => 'integer'];
    }
}
