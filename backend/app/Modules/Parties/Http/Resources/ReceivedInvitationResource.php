<?php

declare(strict_types=1);

namespace App\Modules\Parties\Http\Resources;

use App\Modules\Parties\Data\ReceivedInvitationData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Jamais de jeton, de code d'appariement ni d'adresse e-mail : l'invitation se désigne par son identifiant.
 *
 * @property ReceivedInvitationData $resource
 */
final class ReceivedInvitationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->resource->id,
            'kind' => $this->resource->kind->value,
            'organization' => ['name' => $this->resource->organizationName],
            'invited_by' => $this->resource->inviterName,
            'role' => $this->resource->role,
            'scope' => $this->resource->scopeLabel,
            'message' => $this->resource->message,
            'expires_at' => $this->resource->expiresAt->toIso8601String(),
            'expired' => $this->resource->expired,
            'requires_two_factor' => $this->resource->requiresTwoFactor,
        ];
    }
}
