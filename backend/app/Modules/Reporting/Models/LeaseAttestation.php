<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Models;

use App\Modules\Reporting\Enums\AttestationType;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;
use LogicException;

/**
 * @property string $id
 * @property string $organization_id
 * @property string $lease_id
 * @property AttestationType $type
 * @property Carbon|null $period_start
 * @property Carbon|null $period_end
 * @property Carbon|null $as_of
 * @property string $number
 * @property string $issued_document_id
 * @property string $stored_file_id
 * @property string $fingerprint
 * @property array<string, mixed> $snapshot
 * @property string $currency
 * @property int|null $rent_amount
 * @property int|null $charges_amount
 * @property int|null $total_amount
 * @property string $idempotency_key
 * @property string $request_hash
 * @property string|null $created_by_user_id
 * @property Carbon $issued_at
 */
final class LeaseAttestation extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    protected static function booted(): void
    {
        self::updating(function (): never {
            throw new LogicException('Une attestation émise ne se modifie jamais.');
        });
        self::deleting(function (): never {
            throw new LogicException('Une attestation émise ne se supprime jamais.');
        });
    }

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return ['snapshot'];
    }

    protected function casts(): array
    {
        return [
            'type' => AttestationType::class,
            'period_start' => 'date:Y-m-d',
            'period_end' => 'date:Y-m-d',
            'as_of' => 'date:Y-m-d',
            'snapshot' => 'array',
            'rent_amount' => 'integer',
            'charges_amount' => 'integer',
            'total_amount' => 'integer',
            'issued_at' => 'datetime',
        ];
    }
}
