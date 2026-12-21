<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Data\TokenReauthenticationData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property TokenReauthenticationData $resource
 */
final class TokenReauthenticationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'method' => $this->resource->method,
            'confirmed_at' => $this->resource->confirmedAt->toIso8601String(),
            'expires_at' => $this->resource->expiresAt->toIso8601String(),
        ];
    }
}
