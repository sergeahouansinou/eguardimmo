<?php

declare(strict_types=1);

namespace App\Modules\Properties\Models;

use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Photo d'un lot ; le fichier vit dans Documents (`stored_file_id`, sans clé étrangère). `cover_unit_key` est une colonne générée : jamais écrite.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $unit_id
 * @property string $stored_file_id
 * @property int $position
 * @property bool $is_cover
 * @property string|null $caption
 * @property Carbon $created_at
 */
final class UnitPhoto extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id', 'cover_unit_key'];

    /**
     * @return list<string>
     */
    public function auditExcluded(): array
    {
        return ['cover_unit_key'];
    }

    protected function casts(): array
    {
        return [
            'position' => 'integer',
            'is_cover' => 'boolean',
            'created_at' => 'datetime',
        ];
    }
}
