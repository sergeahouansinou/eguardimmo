<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Models;

use App\Modules\Inspections\Enums\ElementCondition;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Carbon;

/**
 * Ligne saisie pendant l'état des lieux ; en ajout seul (ADR 0060). Les libellés de zone et de type sont du texte : le catalogue n'est qu'une aide à la saisie.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $inspection_id
 * @property string $zone
 * @property string $type
 * @property ElementCondition $condition
 * @property string|null $comment
 * @property string|null $meter_reading
 * @property int $position
 * @property string $client_id
 * @property Carbon $created_at
 */
final class InspectionElement extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $fillable = ['inspection_id', 'zone', 'type', 'condition', 'comment', 'meter_reading', 'position', 'client_id'];

    protected function casts(): array
    {
        return ['condition' => ElementCondition::class, 'meter_reading' => 'decimal:3'];
    }

    /**
     * @return HasMany<InspectionElementPhoto, $this>
     */
    public function photos(): HasMany
    {
        return $this->hasMany(InspectionElementPhoto::class, 'element_id');
    }
}
