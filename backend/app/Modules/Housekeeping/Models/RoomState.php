<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Models;

use App\Modules\Housekeeping\Enums\RoomCondition;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Un lot sans ligne est « propre » : la ligne naît au premier changement d'état.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $unit_id
 * @property RoomCondition $condition
 * @property string|null $note
 * @property Carbon|null $last_cleaned_at
 */
final class RoomState extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $table = 'housekeeping_room_states';

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['note'];
    }

    protected function casts(): array
    {
        return [
            'condition' => RoomCondition::class,
            'last_cleaned_at' => 'datetime',
        ];
    }
}
