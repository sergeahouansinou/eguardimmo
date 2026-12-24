<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Models;

use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $intervention_id
 * @property int $position
 * @property string $label
 * @property bool $done
 * @property Carbon|null $done_at
 * @property string|null $done_by_user_id
 */
final class InterventionChecklistItem extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'position' => 'integer',
            'done' => 'boolean',
            'done_at' => 'datetime',
        ];
    }
}
