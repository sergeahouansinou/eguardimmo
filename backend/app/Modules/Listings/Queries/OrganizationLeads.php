<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Identity\PublicApi\AccountContacts;
use App\Modules\Listings\Data\LeadPageData;
use App\Modules\Listings\Data\LeadViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\LeadSource;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use App\Modules\Listings\Support\RequesterName;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;
use Illuminate\Support\Str;

/**
 * Demandes de visite reçues par l'organisation courante : le scope global du modèle fait le cloisonnement.
 */
final readonly class OrganizationLeads
{
    public function __construct(private AccountContacts $comptes, private CityDirectory $villes) {}

    public function get(string $id): ListingLead
    {
        return (Str::isUuid($id) ? ListingLead::query()->find($id) : null) ?? throw ErrorCode::LeadNotFound->problem();
    }

    public function view(ListingLead $demande): LeadViewData
    {
        return $this->many([$demande])[0];
    }

    public function page(?LeadStatus $statut, ?string $annonceId, int $parPage, ?string $apres): LeadPageData
    {
        $page = ListingLead::query()
            ->when($statut !== null, fn (Builder $q) => $q->where('status', $statut?->value))
            ->when($annonceId !== null, fn (Builder $q) => $q->where('listing_id', $annonceId))
            ->orderByDesc('id')
            ->cursorPaginate($parPage, cursor: $apres === null ? null : Cursor::fromEncoded($apres));

        /** @var list<ListingLead> $demandes */
        $demandes = array_values($page->items());

        return new LeadPageData($this->many($demandes), $page->hasMorePages(), $page->nextCursor()?->encode());
    }

    /**
     * @param  list<ListingLead>  $demandes
     * @return list<LeadViewData>
     */
    private function many(array $demandes): array
    {
        $annonces = Listing::query()
            ->whereIn('id', array_values(array_unique(array_map(fn (ListingLead $d): string => $d->listing_id, $demandes))))
            ->get(['id', 'public_ref', 'title', 'status', 'city_id', 'price_minor', 'currency', 'price_unit'])
            ->keyBy('id');
        $villes = $this->villes->findMany(array_values(array_unique(array_filter($annonces->map(fn (Listing $a): ?string => $a->city_id)->all()))));
        $voyageurs = array_values(array_unique(array_filter(array_map(fn (ListingLead $d): ?string => $d->user_id, $demandes))));
        $noms = $voyageurs === [] ? [] : $this->comptes->contacts($voyageurs);

        return array_map(function (ListingLead $d) use ($annonces, $villes, $noms): LeadViewData {
            $annonce = $annonces->get($d->listing_id) ?? throw ErrorCode::ListingNotFound->problem();
            $marketplace = $d->user_id !== null;

            return new LeadViewData(
                id: $d->id,
                status: $d->status,
                source: $marketplace ? LeadSource::App : ($d->source ?? LeadSource::Other),
                listingId: $d->listing_id,
                listingRef: $annonce->public_ref,
                listingTitle: $annonce->title,
                listingStatus: $annonce->status,
                listingCity: $annonce->city_id === null ? null : ($villes[$annonce->city_id]->name ?? null),
                listingPriceMinor: $annonce->price_minor,
                listingCurrency: $annonce->currency,
                listingPriceUnit: $annonce->price_unit,
                requestedSlot: $d->requested_slot,
                message: $d->message,
                createdAt: $d->created_at,
                answeredAt: $d->answered_at,
                eventId: $d->event_id,
                requesterName: $marketplace
                    ? RequesterName::of(isset($noms[$d->user_id]) ? $noms[$d->user_id]->name : null)
                    : (string) $d->prospect_name,
                requesterEmail: $marketplace ? null : $d->prospect_email,
                requesterPhone: $marketplace ? null : $d->prospect_phone,
            );
        }, $demandes);
    }
}
