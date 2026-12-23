<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Resources;

use App\Modules\Leases\Models\LeaseSignatureRequest;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Vue de l'agence : l'état du parcours et l'empreinte du document, jamais la précision libre du refus ni l'IP du signataire.
 *
 * @mixin LeaseSignatureRequest
 */
final class SignatureRequestResource extends JsonResource
{
    public function __construct(LeaseSignatureRequest $resource, private readonly bool $leaseChanged = false)
    {
        parent::__construct($resource);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'lease_id' => $this->lease_id,
            'party_id' => $this->party_id,
            'status' => $this->effectiveStatus()->value,
            'expires_at' => $this->expires_at->toIso8601String(),
            'created_at' => $this->created_at->toIso8601String(),
            'signed_at' => $this->signed_at?->toIso8601String(),
            'refused_at' => $this->refused_at?->toIso8601String(),
            'refusal_reason' => $this->refusal_reason?->value,
            'closed_at' => $this->closed_at?->toIso8601String(),
            'document' => ['name' => $this->document_name, 'size_bytes' => $this->document_size, 'pages' => $this->document_pages, 'sha256' => $this->document_sha256],
            'signed_name' => $this->signed_name,
            'lease_changed_since_sent' => $this->leaseChanged,
        ];
    }
}
