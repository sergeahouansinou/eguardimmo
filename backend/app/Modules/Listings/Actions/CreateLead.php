<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewLeadData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use Illuminate\Support\Facades\DB;

final readonly class CreateLead
{
    /**
     * Suppose le contexte d'organisation : l'annonce est cherchée dans l'organisation courante, la demande y naît « nouvelle ».
     * Pas d'événement VisitRequested : il est réservé aux demandes du marketplace.
     */
    public function handle(NewLeadData $donnees): ListingLead
    {
        return DB::transaction(function () use ($donnees): ListingLead {
            $annonce = Listing::query()->find($donnees->listingId) ?? throw ErrorCode::ListingNotFound->problem();

            if ($annonce->status === ListingStatus::Archived) {
                throw ErrorCode::ListingArchived->problem();
            }

            $demande = new ListingLead;
            $demande->forceFill([
                'listing_id' => $annonce->id,
                'user_id' => null,
                'prospect_name' => $donnees->name,
                'prospect_email' => $donnees->email,
                'prospect_phone' => $donnees->phone,
                'source' => $donnees->source,
                'requested_slot' => $donnees->requestedSlot,
                'message' => $donnees->message,
                'status' => LeadStatus::New,
                'created_by' => $donnees->createdBy,
            ])->save();

            return $demande;
        });
    }
}
