<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Resources\Tenant;

use App\Modules\Leases\Models\LeaseSignatureRequest;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @mixin LeaseSignatureRequest
 */
final class TenantSignatureSummaryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'status' => $this->effectiveStatus()->value,
            'landlord_name' => $this->facts['landlord_name'] ?? '',
            'title' => $this->facts['title'] ?? '',
            'expires_at' => $this->expires_at->toIso8601String(),
            'created_at' => $this->created_at->toIso8601String(),
            'signed_at' => $this->signed_at?->toIso8601String(),
            'refused_at' => $this->refused_at?->toIso8601String(),
        ];
    }
}
