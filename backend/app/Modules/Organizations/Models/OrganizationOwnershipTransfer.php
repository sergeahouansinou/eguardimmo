<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Models;

use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Passage de la titularité d'une organisation à un autre membre actif (ADR 0047). Un seul transfert en attente par organisation
 * (`open_organization_id` est une colonne générée unique) ; seuls l'état, le motif de refus et la date de réponse changent.
 *
 * @property string $id
 * @property string $organization_id
 * @property string $from_member_id
 * @property string $to_member_id
 * @property string $from_user_id
 * @property string $to_user_id
 * @property OwnershipTransferStatus $status
 * @property string|null $reason
 * @property string|null $refusal_reason
 * @property Carbon $initiated_at
 * @property Carbon $expires_at
 * @property Carbon|null $responded_at
 */
final class OrganizationOwnershipTransfer extends Model
{
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    public function effectiveStatus(): OwnershipTransferStatus
    {
        return $this->status === OwnershipTransferStatus::Pending && $this->expires_at->isPast()
            ? OwnershipTransferStatus::Expired
            : $this->status;
    }

    public function isOpen(): bool
    {
        return $this->effectiveStatus() === OwnershipTransferStatus::Pending;
    }

    protected function casts(): array
    {
        return [
            'status' => OwnershipTransferStatus::class,
            'initiated_at' => 'datetime',
            'expires_at' => 'datetime',
            'responded_at' => 'datetime',
        ];
    }
}
