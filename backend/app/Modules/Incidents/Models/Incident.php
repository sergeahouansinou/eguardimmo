<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Models;

use App\Modules\Incidents\Database\Factories\IncidentFactory;
use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Attributes\UseFactory;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

/**
 * Anomalie constatée sur un élément d'un lot. `inspection_id` et `inspection_element_id` sont des références réservées : aucune
 * vérification croisée tant que le registre des éléments d'état des lieux n'existe pas.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $unit_id
 * @property string|null $property_id
 * @property string|null $lease_id
 * @property string $zone
 * @property string $element
 * @property IncidentCondition|null $condition
 * @property string|null $condition_note
 * @property string|null $inspection_id
 * @property string|null $inspection_element_id
 * @property IncidentPriority $priority
 * @property IncidentStatus $status
 * @property string $description
 * @property string $reported_by_user_id
 * @property Carbon $reported_on
 * @property Carbon|null $resolved_on
 * @property string|null $client_id
 * @property int $lock_version
 * @property CarbonInterface|null $created_at
 */
#[UseFactory(IncidentFactory::class)]
final class Incident extends Model
{
    use Auditable;
    use BelongsToOrganization;

    /** @use HasFactory<IncidentFactory> */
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
        return ['description', 'condition_note'];
    }

    protected function casts(): array
    {
        return [
            'condition' => IncidentCondition::class,
            'priority' => IncidentPriority::class,
            'status' => IncidentStatus::class,
            'reported_on' => 'date:Y-m-d',
            'resolved_on' => 'date:Y-m-d',
            'lock_version' => 'integer',
        ];
    }
}
