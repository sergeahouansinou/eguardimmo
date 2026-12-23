<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Resources\Tenant;

use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Modules\Leases\Models\LeaseSignatureRequest;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Le document à signer, tel que le locataire le voit : ni l'identifiant de sa fiche, ni celui du fichier, ni l'IP du journal.
 * `status` est le statut effectif : une demande échue ou dont le bail a changé n'est plus « pending ». Les faits sont ceux figés à l'envoi.
 *
 * @mixin LeaseSignatureRequest
 */
final class TenantSignatureRequestResource extends JsonResource
{
    public function __construct(LeaseSignatureRequest $resource, private readonly ?SignatureRequestStatus $effective = null)
    {
        parent::__construct($resource);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $statut = $this->effective ?? $this->effectiveStatus();

        return [
            'id' => $this->id,
            'status' => $statut->value,
            'expires_at' => $this->expires_at->toIso8601String(),
            'created_at' => $this->created_at->toIso8601String(),
            'signed_at' => $this->signed_at?->toIso8601String(),
            'refused_at' => $this->refused_at?->toIso8601String(),
            'refusal_reason' => $this->refusal_reason?->value,
            'document' => [
                'name' => $this->document_name,
                'size_bytes' => $this->document_size,
                'pages' => $this->document_pages,
                'sha256' => $this->document_sha256,
            ],
            'signer' => ['name' => $this->signed_name ?? $this->facts['tenant_name'] ?? ''],
            'lease' => $this->facts,
            'signature' => $this->signed_at === null ? null : ['kind' => $this->signature_kind?->value, 'name' => $this->signed_name, 'signed_at' => $this->signed_at->toIso8601String()],
        ];
    }
}
