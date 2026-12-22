<?php

declare(strict_types=1);

namespace App\Modules\Planning\Models;

use App\Modules\Planning\Database\Factories\PlanningAssignmentFactory;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Un collaborateur sur un service publié, un jour donné.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $service_id
 * @property string $user_id
 * @property string $on_date
 * @property string|null $notes
 * @property string $assigned_by_user_id
 * @property CarbonInterface|null $created_at
 */
#[UseFactory(PlanningAssignmentFactory::class)]
final class PlanningAssignment extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<PlanningAssignmentFactory> */
    use HasFactory;

    use HasUuids;
    use SoftDeletes;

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
     * @return BelongsTo<PlanningService, $this>
     */
    public function service(): BelongsTo
    {
        return $this->belongsTo(PlanningService::class, 'service_id');
    }
}
