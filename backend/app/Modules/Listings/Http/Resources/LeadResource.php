<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Resources;

use App\Modules\Listings\Data\LeadViewData;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * Le demandeur n'est connu de l'agence que par son prénom et l'initiale de son nom : ni e-mail, ni téléphone.
 *
 * @property LeadViewData $resource
 */
final class LeadResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $d = $this->resource;

        return [
            'id' => $d->id,
            'status' => $d->status->value,
            'listing' => ['id' => $d->listingId, 'public_ref' => $d->listingRef, 'title' => $d->listingTitle],
            'requested_slot' => $d->requestedSlot,
            'message' => $d->message,
            'created_at' => $d->createdAt?->toIso8601String(),
            'answered_at' => $d->answeredAt?->toIso8601String(),
            'event_id' => $d->eventId,
            'requester' => ['display_name' => $d->requesterName],
        ];
    }
}
