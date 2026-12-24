<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Models;

use App\Modules\Housekeeping\Database\Factories\HousekeepingTaskFactory;
use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $reference
 * @property string $property_id
 * @property string|null $unit_id
 * @property CleaningType $cleaning_type
 * @property Priority $priority
 * @property TaskStatus $status
 * @property string $scheduled_on
 * @property string|null $assignee_user_id
 * @property Carbon|null $assigned_at
 * @property Carbon|null $started_at
 * @property Carbon|null $completed_at
 * @property Carbon|null $inspected_at
 * @property string|null $inspected_by_user_id
 * @property string|null $notes
 * @property string|null $client_id
 * @property string $created_by_user_id
 * @property-read Collection<int, HousekeepingTaskItem> $items
 */
#[UseFactory(HousekeepingTaskFactory::class)]
final class HousekeepingTask extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<HousekeepingTaskFactory> */
    use HasFactory;

    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['notes'];
    }

    /**
     * @return HasMany<HousekeepingTaskItem, $this>
     */
    public function items(): HasMany
    {
        return $this->hasMany(HousekeepingTaskItem::class, 'task_id')->orderBy('position');
    }

    protected function casts(): array
    {
        return [
            'cleaning_type' => CleaningType::class,
            'priority' => Priority::class,
            'status' => TaskStatus::class,
            'assigned_at' => 'datetime',
            'started_at' => 'datetime',
            'completed_at' => 'datetime',
            'inspected_at' => 'datetime',
        ];
    }
}
