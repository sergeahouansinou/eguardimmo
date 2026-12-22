<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Models;

use App\Modules\Inspections\Enums\CatalogKind;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;

/**
 * Suggestion de saisie propre à l'organisation, en plus du catalogue de base défini en code.
 *
 * @property string $id
 * @property string $organization_id
 * @property CatalogKind $kind
 * @property string $name
 * @property string $name_key
 * @property int|null $floor
 */
final class InspectionCatalogEntry extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $fillable = ['kind', 'name', 'name_key', 'floor'];

    protected function casts(): array
    {
        return ['kind' => CatalogKind::class, 'floor' => 'integer'];
    }
}
