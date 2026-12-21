<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Identity\PublicApi\AccountContacts;
use App\Modules\Listings\Data\LeadPageData;
use App\Modules\Listings\Data\LeadViewData;
use App\Modules\Listings\Enums\ErrorCode;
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
    public function __construct(private AccountContacts $comptes) {}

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
        $annonces = Listing::query()->whereIn('id', array_values(array_unique(array_map(fn (ListingLead $d): string => $d->listing_id, $demandes))))->get(['id', 'public_ref', 'title'])->keyBy('id');
        $noms = $this->comptes->contacts(array_values(array_unique(array_map(fn (ListingLead $d): string => $d->user_id, $demandes))));

        return array_map(fn (ListingLead $d): LeadViewData => new LeadViewData(
            id: $d->id,
            status: $d->status,
            listingId: $d->listing_id,
            listingRef: (string) ($annonces[$d->listing_id]->public_ref ?? ''),
            listingTitle: $annonces[$d->listing_id]->title ?? null,
            requestedSlot: $d->requested_slot,
            message: $d->message,
            createdAt: $d->created_at,
            answeredAt: $d->answered_at,
            eventId: $d->event_id,
            requesterName: RequesterName::of(isset($noms[$d->user_id]) ? $noms[$d->user_id]->name : null),
        ), $demandes);
    }
}
