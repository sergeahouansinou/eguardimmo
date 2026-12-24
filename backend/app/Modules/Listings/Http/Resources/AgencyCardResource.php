<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\AgencyViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Agence en liste : référence opaque, jamais l'identifiant de l'organisation ni son statut.
 *
 * @property AgencyViewData $resource
 */
final class AgencyCardResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;

        return [
            'ref' => $a->ref,
            'name' => $a->name,
            'address' => $a->addressLine.', '.$a->city,
            'listings_count' => $a->listingsCount,
            'has_phone' => $a->phone !== null,
            'has_email' => $a->email !== null,
            'verified' => $a->verified,
        ];
    }
}
