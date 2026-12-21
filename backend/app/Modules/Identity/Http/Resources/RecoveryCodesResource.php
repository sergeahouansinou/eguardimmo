<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Codes de secours : rendus une seule fois, à la création ou à la régénération.
 *
 * @property list<string> $resource
 */
final class RecoveryCodesResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return ['recovery_codes' => $this->resource];
    }
}
