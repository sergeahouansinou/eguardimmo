<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Http\Resources;

use App\Modules\Organizations\Data\SettingsEntryData;
use App\Modules\Organizations\Support\OrganizationContext;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property SettingsEntryData $resource
 */
final class SettingsEntryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $valeurs = $this->resource->values;

        if (is_string($valeurs['iban'] ?? null) && ! OrganizationContext::member($request)->role->managesTeam()) {
            $valeurs['iban'] = '•••• '.substr($valeurs['iban'], -4);
        }

        return [
            'section' => $this->resource->section->value,
            'customized' => $this->resource->customized(),
            'updated_at' => $this->resource->updatedAt?->toIso8601String(),
            'values' => $valeurs,
        ];
    }
}
