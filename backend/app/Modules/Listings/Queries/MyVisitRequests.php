<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\VisitHistoryEntryData;
use App\Modules\Listings\Data\VisitHistoryPageData;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use App\Shared\Tenancy\AcrossOrganizations;
use Carbon\CarbonImmutable;
use Illuminate\Pagination\Cursor;

/**
 * Demandes de visite d'un compte : la clé est toujours l'identifiant du compte authentifié, jamais une donnée du client.
 * Une annonce retirée du catalogue reste lisible ici : la demande est l'historique du voyageur.
 */
final readonly class MyVisitRequests
{
    public function __construct(private ListingViews $vues) {}

    public function page(string $userId, int $parPage, ?string $apres): VisitHistoryPageData
    {
        $page = AcrossOrganizations::query(ListingLead::class)
            ->where('user_id', $userId)
            ->orderByDesc('id')
            ->cursorPaginate($parPage, cursor: $apres === null ? null : Cursor::fromEncoded($apres));

        $demandes = array_values($page->items());
        $annonces = AcrossOrganizations::query(Listing::class)->whereIn('id', array_map(fn (ListingLead $d): string => $d->listing_id, $demandes))->get()->keyBy('id');
        $ordonnees = [];

        foreach ($demandes as $demande) {
            $annonce = $annonces->get($demande->listing_id);

            if ($annonce instanceof Listing) {
                $ordonnees[$demande->listing_id] = $annonce;
            }
        }

        $vues = [];

        foreach ($this->vues->many(array_values($ordonnees), true) as $vue) {
            $vues[$vue->id] = $vue;
        }

        return new VisitHistoryPageData(
            array_map(fn (ListingLead $d): VisitHistoryEntryData => new VisitHistoryEntryData(
                id: $d->id,
                status: $d->status,
                requestedSlot: $d->requested_slot,
                message: $d->message,
                createdAt: $d->created_at === null ? null : CarbonImmutable::instance($d->created_at),
                answeredAt: $d->answered_at === null ? null : CarbonImmutable::instance($d->answered_at),
                listing: $vues[$d->listing_id] ?? null,
            ), $demandes),
            $page->hasMorePages(),
            $page->nextCursor()?->encode(),
        );
    }
}
