<?php

declare(strict_types=1);

namespace App\Modules\Leases\Models;

use App\Modules\Leases\Enums\SignatureKind;
use App\Modules\Leases\Enums\SignatureRefusalReason;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Shared\Audit\Auditable;
use App\Shared\Tenancy\BelongsToOrganization;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Parcours de signature du bail par un locataire (ADR 0048) : le document est figé à l'envoi (`document_sha256`), la demande
 * close (signée, refusée, annulée, expirée, remplacée) ne change plus (déclencheur de base, ADR 0017).
 *
 * @property string $id
 * @property string $organization_id
 * @property string $lease_id
 * @property string $party_id
 * @property string $signer_user_id
 * @property SignatureRequestStatus $status
 * @property int $lease_lock_version
 * @property string $document_file_id
 * @property string $document_name
 * @property string $document_sha256
 * @property int $document_size
 * @property int|null $document_pages
 * @property array<string, mixed> $facts
 * @property string $sent_by_user_id
 * @property Carbon $expires_at
 * @property Carbon|null $signed_at
 * @property SignatureKind|null $signature_kind
 * @property string|null $signed_name
 * @property Carbon|null $refused_at
 * @property SignatureRefusalReason|null $refusal_reason
 * @property string|null $refusal_note
 * @property Carbon|null $closed_at
 * @property Carbon $created_at
 */
final class LeaseSignatureRequest extends Model
{
    use Auditable;
    use BelongsToOrganization;
    use HasUuids;

    protected $dateFormat = 'Y-m-d H:i:s.u';

    protected $guarded = ['id', 'organization_id'];

    /**
     * Un parcours ouvert dont la date est passée n'est plus signable, même si la commande d'expiration n'a pas encore tourné.
     */
    public function effectiveStatus(): SignatureRequestStatus
    {
        return $this->status === SignatureRequestStatus::Pending && $this->expires_at->isPast() ? SignatureRequestStatus::Expired : $this->status;
    }

    /**
     * @return list<string>
     */
    public function auditExcluded(): array
    {
        return ['refusal_note', 'signed_name', 'live_key'];
    }

    /**
     * @return list<string>
     */
    public function auditMasked(): array
    {
        return [];
    }

    protected function casts(): array
    {
        return [
            'status' => SignatureRequestStatus::class,
            'signature_kind' => SignatureKind::class,
            'refusal_reason' => SignatureRefusalReason::class,
            'facts' => 'array',
            'expires_at' => 'datetime',
            'signed_at' => 'datetime',
            'refused_at' => 'datetime',
            'closed_at' => 'datetime',
            'refusal_note' => 'encrypted',
        ];
    }
}
