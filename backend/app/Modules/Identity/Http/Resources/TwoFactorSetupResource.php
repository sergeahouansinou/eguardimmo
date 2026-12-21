<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use App\Modules\Identity\Data\TwoFactorSetupData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property TwoFactorSetupData $resource
 */
final class TwoFactorSetupResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            'secret' => $this->resource->secret,
            'otpauth_uri' => $this->resource->otpauthUri,
            'qr_svg' => $this->resource->qrSvg,
            'expires_at' => $this->resource->expiresAt->toIso8601String(),
        ];
    }
}
