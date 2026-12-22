<?php

declare(strict_types=1);

namespace App\Modules\Planning\Models;

use App\Modules\Planning\Database\Factories\PlanningUnavailabilityFactory;
use App\Modules\Planning\Enums\UnavailabilityType;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * Période d'absence d'un collaborateur. « Approuvée » se déduit de `approved_at` ; une indisponibilité approuvée ne se supprime plus.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $user_id
 * @property UnavailabilityType $type
 * @property string $start_on
 * @property string $end_on
 * @property string|null $reason
 * @property CarbonInterface|null $approved_at
 * @property string|null $approved_by_user_id
 * @property string $created_by_user_id
 * @property CarbonInterface|null $created_at
 */
#[UseFactory(PlanningUnavailabilityFactory::class)]
final class PlanningUnavailability extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<PlanningUnavailabilityFactory> */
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
        return ['reason'];
    }

    protected function casts(): array
    {
        return [
            'type' => UnavailabilityType::class,
            'approved_at' => 'datetime',
        ];
    }
}
