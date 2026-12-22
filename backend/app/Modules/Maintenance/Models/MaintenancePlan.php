<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Models;

use App\Modules\Maintenance\Enums\PlanFrequency;
use App\Modules\Maintenance\Enums\Priority;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $reference
 * @property string $equipment_id
 * @property string $title
 * @property string|null $description
 * @property PlanFrequency $frequency
 * @property Priority $priority
 * @property int|null $estimated_minutes
 * @property string|null $assignee_user_id
 * @property bool $is_active
 * @property Carbon $next_due_on
 * @property Carbon|null $last_run_on
 * @property string|null $notes
 * @property string|null $created_by_user_id
 * @property string|null $idempotency_key
 * @property string|null $request_hash
 * @property int $lock_version
 * @property Carbon|null $created_at
 * @property Carbon|null $deleted_at
 */
final class MaintenancePlan extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;
    use SoftDeletes;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return BelongsTo<Equipment, $this>
     */
    public function equipment(): BelongsTo
    {
        return $this->belongsTo(Equipment::class, 'equipment_id');
    }

    /**
     * @return HasMany<MaintenancePlanItem, $this>
     */
    public function items(): HasMany
    {
        return $this->hasMany(MaintenancePlanItem::class, 'maintenance_plan_id')->orderBy('position');
    }

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['description', 'notes'];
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
            'frequency' => PlanFrequency::class,
            'priority' => Priority::class,
            'estimated_minutes' => 'integer',
            'is_active' => 'boolean',
            'next_due_on' => 'date:Y-m-d',
            'last_run_on' => 'date:Y-m-d',
            'lock_version' => 'integer',
        ];
    }
}
