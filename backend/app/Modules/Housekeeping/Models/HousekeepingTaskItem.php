<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Models;

use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $task_id
 * @property int $position
 * @property string $label
 * @property Carbon|null $done_at
 */
final class HousekeepingTaskItem extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'position' => 'integer',
            'done_at' => 'datetime',
        ];
    }
}
