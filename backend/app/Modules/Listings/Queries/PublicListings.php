<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Data\ListingFilters;
use App\Modules\Listings\Data\ListingPageData;
use App\Modules\Listings\Data\ListingViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ListingSort;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Support\PublicRef;
use App\Modules\Listings\Support\SearchText;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Shared\Tenancy\AcrossOrganizations;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;

/**
 * Lectures publiques : annonces publiées des organisations non suspendues.
 */
final readonly class PublicListings
{
    public function __construct(
        private ListingViews $vues,
        private CityDirectory $villes,
        private OrganizationDirectory $organisations,
    ) {}

    public function published(string $ref): Listing
    {
        return (PublicRef::isValid($ref) ? $this->base()->where('public_ref', $ref)->first() : null) ?? throw ErrorCode::ListingNotFound->problem();
    }

    public function show(string $ref): ListingViewData
    {
        return $this->vues->one($this->published($ref), true);
    }

    public function count(ListingFilters $filtres): int
    {
        return $this->filtered($filtres)?->count() ?? 0;
    }

    public function search(ListingFilters $filtres, ?string $organizationId = null): ListingPageData
    {
        $requete = $this->filtered($filtres, $organizationId);

        if ($requete === null) {
            return new ListingPageData([], false, null);
        }

        [$colonnes, $requete] = $this->tri($requete, $filtres->sort);
        $page = $requete->cursorPaginate($filtres->perPage, cursor: $filtres->after === null ? null : Cursor::fromEncoded($filtres->after));

        /** @var list<Listing> $annonces */
        $annonces = array_values($page->items());
        $suivant = $page->nextCursor();

        return new ListingPageData(
            $this->vues->many($annonces, true),
            $page->hasMorePages(),
            $suivant === null ? null : self::encode($suivant, $colonnes),
        );
    }

    /**
     * Les colonnes de tri du curseur voyagent en chaîne : c'est ce que la validation du curseur attend.
     *
     * @return array<string, string> colonne => règle de validation
     */
    public static function cursorColumns(ListingSort $tri): array
    {
        return match ($tri) {
            ListingSort::PriceAsc, ListingSort::PriceDesc => ['price_minor' => 'integer', 'id' => 'uuid'],
            ListingSort::Relevance, ListingSort::Recent => ['published_at' => 'date', 'id' => 'uuid'],
        };
    }

    /**
     * Null quand aucune annonce ne peut correspondre : lieu inconnu, ou terme sans aucun caractère comparable (idéogrammes, émojis), qui ne doit jamais valoir « tout ».
     *
     * @return Builder<Listing>|null
     */
    public function filtered(ListingFilters $filtres, ?string $organizationId = null): ?Builder
    {
        $ville = $filtres->place === null ? null : $this->villes->findBySlug($filtres->place);

        if ($filtres->place !== null && $ville === null) {
            return null;
        }

        if ($filtres->query !== null && SearchText::normalize($filtres->query) === '') {
            return null;
        }

        $requete = $this->base()
            ->when($organizationId !== null, fn (Builder $q) => $q->where('organization_id', $organizationId))
            ->when($ville !== null, fn (Builder $q) => $q->where('city_id', $ville?->id))
            ->when($filtres->kind !== null, fn (Builder $q) => $q->where('kind', $filtres->kind?->value))
            ->when($filtres->category !== null, fn (Builder $q) => $q->where('category', $filtres->category?->value))
            ->when($filtres->guests !== null, fn (Builder $q) => $q->where('capacity', '>=', $filtres->guests))
            ->when($filtres->minPrice !== null, fn (Builder $q) => $q->where('price_minor', '>=', $filtres->minPrice))
            ->when($filtres->maxPrice !== null, fn (Builder $q) => $q->where('price_minor', '<=', $filtres->maxPrice))
            ->when($filtres->query !== null, fn (Builder $q) => $q->whereRaw('title_search LIKE ? ESCAPE \''.SearchText::ESCAPE.'\'', [SearchText::contains((string) $filtres->query)]));

        foreach ($filtres->amenities as $equipement) {
            $requete->whereJsonContains('amenities', $equipement);
        }

        return $requete;
    }

    /**
     * @return Builder<Listing>
     */
    private function base(): Builder
    {
        return AcrossOrganizations::query(Listing::class)
            ->where('status', ListingStatus::Published->value)
            ->whereNotIn('organization_id', $this->organisations->suspendedIds());
    }

    /**
     * @param  Builder<Listing>  $requete
     * @return array{list<string>, Builder<Listing>}
     */
    private function tri(Builder $requete, ListingSort $tri): array
    {
        $ordonnee = match ($tri) {
            ListingSort::PriceAsc => $requete->orderBy('price_minor')->orderBy('id'),
            ListingSort::PriceDesc => $requete->orderByDesc('price_minor')->orderByDesc('id'),
            ListingSort::Relevance, ListingSort::Recent => $requete->orderByDesc('published_at')->orderByDesc('id'),
        };

        return [array_keys(self::cursorColumns($tri)), $ordonnee];
    }

    /**
     * @param  list<string>  $colonnes
     */
    private static function encode(Cursor $curseur, array $colonnes): string
    {
        $parametres = [];

        foreach ($colonnes as $colonne) {
            $parametres[$colonne] = (string) $curseur->parameter($colonne);
        }

        return (new Cursor($parametres, $curseur->pointsToNextItems()))->encode();
    }
}
