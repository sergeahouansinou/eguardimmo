<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Http\Resources;

use App\Modules\Bookings\Data\QuoteData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Devis de l'agence propriétaire : celui du voyageur, avec le taux de frais et la référence de la réservation qui chevauche le séjour.
 *
 * @property QuoteData $resource
 */
final class OrganizationQuoteResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        return [
            ...(new QuoteResource($this->resource))->toArray($request),
            'service_fee_rate' => $this->resource->pricing->feeBasisPoints,
            'conflict_reference' => $this->resource->conflictReference,
        ];
    }
}
