<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\VisitHistoryEntryData;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Support\ListingPhotoRules;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Historique du voyageur : la demande et un résumé de l'annonce (ville et quartier seulement, jamais l'organisation ni l'identifiant).
 * `available` dit si la fiche publique existe encore.
 *
 * @property VisitHistoryEntryData $resource
 */
final class VisitHistoryResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $d = $this->resource;
        $a = $d->listing;

        return [
            'id' => $d->id,
            'status' => $d->status->value,
            'requested_slot' => $d->requestedSlot,
            'message' => $d->message,
            'created_at' => $d->createdAt?->toIso8601String(),
            'answered_at' => $d->answeredAt?->toIso8601String(),
            'listing' => $a === null ? null : [
                'ref' => $a->ref,
                'title' => $a->title,
                'city' => $a->city === null ? null : ['slug' => $a->city->slug, 'name' => $a->city->name, 'postal_code' => $a->city->postalCode],
                'neighbourhood' => $a->neighbourhood,
                'price' => ['amount' => $a->priceMinor, 'currency' => $a->currency],
                'price_unit' => $a->priceUnit->value,
                'host' => ['name' => $a->hostName],
                'cover_url' => $a->photos === [] || $a->status !== ListingStatus::Published ? null : ListingPhotoRules::url($a->ref, $a->photos[0]->id),
                'available' => $a->status === ListingStatus::Published,
            ],
        ];
    }
}
