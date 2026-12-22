<?php

declare(strict_types=1);

namespace App\Modules\Listings\Listeners;

use App\Modules\Identity\Events\AccountDeleted;
use App\Modules\Listings\Models\AgencyReport;
use App\Modules\Listings\Models\ListingFavorite;
use App\Modules\Listings\Models\ListingReport;
use App\Modules\Listings\Models\ListingReview;
use Illuminate\Support\Facades\DB;

/**
 * Le compte est marqué supprimé : ses favoris n'ont plus d'objet, le texte libre de ses demandes de visite, de ses avis et de ses signalements s'efface (la note reste dans la moyenne, sous le nom « Voyageur »).
 */
final class EraseDeletedAccountData
{
    public function handle(AccountDeleted $evenement): void
    {
        DB::transaction(function () use ($evenement): void {
            ListingFavorite::query()->where('user_id', $evenement->userId)->delete();
            ListingReview::query()->where('user_id', $evenement->userId)->update(['comment' => null]);
            ListingReport::query()->where('user_id', $evenement->userId)->update(['details' => null]);
            AgencyReport::query()->where('user_id', $evenement->userId)->update(['details' => null]);
            DB::table('listing_leads')->where('user_id', $evenement->userId)->update(['requested_slot' => '', 'message' => null]);
        });
    }
}
