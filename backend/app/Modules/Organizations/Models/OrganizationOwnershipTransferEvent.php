<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Modules\Organizations\Enums\OwnershipTransferEventKind;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Journal en ajout seul (déclencheur de base, ADR 0017) : l'adresse IP est conservée sous forme d'empreinte, l'agent utilisateur tronqué.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $transfer_id
 * @property OwnershipTransferEventKind $kind
 * @property string|null $actor_user_id
 * @property string|null $ip_hash
 * @property string|null $user_agent
 * @property Carbon $occurred_at
 */
final class OrganizationOwnershipTransferEvent extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    public $timestamps = false;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected function casts(): array
    {
        return [
            'kind' => OwnershipTransferEventKind::class,
            'occurred_at' => 'datetime',
        ];
    }
}
