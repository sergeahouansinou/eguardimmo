<?php

declare(strict_types=1);

namespace App\Modules\Planning\Models;

use App\Modules\Planning\Database\Factories\PlanningServiceFactory;
use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Enums\ServiceType;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Service d'équipe (matin, soir, astreinte…). `recurrence_days` porte les jours ISO 1 (lundi) à 7 (dimanche) ; vide = ponctuel.
 *
 * @property string $id
 * @property string $organization_id
 * @property int $number
 * @property string $name
 * @property ServiceType $type
 * @property ServiceStatus $status
 * @property string $start_time
 * @property string $end_time
 * @property string $color
 * @property list<int>|null $recurrence_days
 * @property string|null $description
 * @property string $created_by_user_id
 * @property CarbonInterface|null $published_at
 * @property CarbonInterface|null $created_at
 */
#[UseFactory(PlanningServiceFactory::class)]
final class PlanningService extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<PlanningServiceFactory> */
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
        return ['description'];
    }

    /**
     * @return HasMany<PlanningAssignment, $this>
     */
    public function assignments(): HasMany
    {
        return $this->hasMany(PlanningAssignment::class, 'service_id');
    }

    protected function casts(): array
    {
        return [
            'type' => ServiceType::class,
            'status' => ServiceStatus::class,
            'number' => 'integer',
            'recurrence_days' => 'array',
            'published_at' => 'datetime',
        ];
    }
}
