<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Models;

use App\Shared\Tenancy\BelongsToOrganization;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Lien entre un incident et une tâche corrective de Planning (sans clé étrangère vers l'autre module).
 *
 * @property string $id
 * @property string $organization_id
 * @property string $incident_id
 * @property string $task_id
 * @property CarbonInterface|null $created_at
 */
final class IncidentTask extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    public const UPDATED_AT = null;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];
}
