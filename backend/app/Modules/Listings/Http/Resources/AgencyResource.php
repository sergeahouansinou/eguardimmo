<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\AgencyViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Fiche publique d'agence : téléphone et e-mail seulement quand l'agence les a rendus publics, sinon null.
 *
 * @property AgencyViewData $resource
 */
final class AgencyResource extends JsonResource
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
            'legal_name' => $a->legalName,
            'siren' => $a->siren,
            'professional_card' => $a->professionalCard,
            'address' => $a->addressLine.', '.$a->city,
            'postal_code' => $a->postalCode,
            'city' => $a->city,
            'verified' => $a->verified,
            'member_since' => $a->memberSince->toDateString(),
            'phone' => $a->phone,
            'email' => $a->email,
            'listings_count' => $a->listingsCount,
            'short_term_count' => $a->shortTermCount,
            'long_term_count' => $a->longTermCount,
            'rating' => $a->ratingAverage === null ? null : ['average' => $a->ratingAverage, 'count' => $a->ratingCount],
        ];
    }
}
