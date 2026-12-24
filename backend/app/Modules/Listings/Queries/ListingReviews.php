<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Identity\Models\User;
use App\Modules\Listings\Data\ReviewFilters;
use App\Modules\Listings\Data\ReviewPageData;
use App\Modules\Listings\Data\ReviewSummaryData;
use App\Modules\Listings\Data\ReviewViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Enums\ReviewSort;
use App\Modules\Listings\Enums\ReviewStatus;
use App\Modules\Listings\Models\ListingReview;
use App\Modules\Listings\Support\ReviewAuthor;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Query\Builder as QueryBuilder;
use Illuminate\Pagination\Cursor;

/**
 * Avis d'une annonce publiée : le public ne voit et ne compte que les avis publiés ; le compte retrouve le sien quel que soit son statut.
 */
final readonly class ListingReviews
{
    public function __construct(private PublicListings $annonces) {}

    public function page(string $ref, ReviewFilters $filtres): ReviewPageData
    {
        $annonceId = $this->annonces->published($ref)->id;

        return $this->paginate(fn (): Builder => $this->published($annonceId), $filtres);
    }

    /**
     * Avis publiés des annonces publiées d'une agence ; l'appelant a déjà vérifié que l'agence est visible.
     */
    public function agencyPage(string $organizationId, ReviewFilters $filtres): ReviewPageData
    {
        return $this->paginate(fn (): Builder => $this->ofAgency($organizationId), $filtres);
    }

    public function agencySummary(string $organizationId): ReviewSummaryData
    {
        return $this->summary(fn (): Builder => $this->ofAgency($organizationId));
    }

    /**
     * @param  callable(): Builder<ListingReview>  $source
     */
    private function paginate(callable $source, ReviewFilters $filtres): ReviewPageData
    {
        $requete = $source()
            ->when($filtres->rating !== null && $filtres->rating <= 3, fn (Builder $q) => $q->where('rating', '<=', 3))
            ->when($filtres->rating !== null && $filtres->rating > 3, fn (Builder $q) => $q->where('rating', $filtres->rating));

        if ($filtres->sort === ReviewSort::Top) {
            $requete->orderByDesc('rating');
        }

        $page = $requete->orderByDesc('created_at')->orderByDesc('id')
            ->cursorPaginate($filtres->perPage, cursor: $filtres->cursor === null ? null : Cursor::fromEncoded($filtres->cursor));

        /** @var list<ListingReview> $avis */
        $avis = array_values($page->items());
        $dernier = $avis === [] ? null : $avis[array_key_last($avis)];

        return new ReviewPageData($this->views($avis), $page->hasMorePages() && $dernier !== null ? self::cursorAfter($dernier, $filtres->sort) : null, $this->summary($source));
    }

    public function mine(string $userId, string $ref): ReviewViewData
    {
        $annonce = $this->annonces->published($ref);
        $avis = ListingReview::query()->where('listing_id', $annonce->id)->where('user_id', $userId)->first() ?? throw ErrorCode::ReviewNotFound->problem();

        return $this->views([$avis])[0];
    }

    /**
     * @param  list<ListingReview>  $avis
     * @return list<ReviewViewData>
     */
    public function views(array $avis): array
    {
        $noms = $avis === [] ? [] : User::query()->whereIn('id', array_map(fn (ListingReview $a): string => $a->user_id, $avis))->pluck('name', 'id')->all();

        return array_map(fn (ListingReview $a): ReviewViewData => new ReviewViewData(
            id: $a->id,
            authorName: ReviewAuthor::name(isset($noms[$a->user_id]) ? (string) $noms[$a->user_id] : null),
            rating: $a->rating,
            comment: $a->comment,
            verifiedStay: $a->verified_stay,
            status: $a->status,
            createdAt: CarbonImmutable::instance($a->created_at),
        ), $avis);
    }

    /**
     * Colonnes de tri portées par le curseur, avec leur règle de validation.
     *
     * @return array<string, string>
     */
    public static function cursorColumns(ReviewSort $tri): array
    {
        return match ($tri) {
            ReviewSort::Recent => ['created_at' => 'date', 'id' => 'uuid'],
            ReviewSort::Top => ['rating' => 'integer', 'created_at' => 'date', 'id' => 'uuid'],
        };
    }

    /**
     * @param  callable(): Builder<ListingReview>  $source
     */
    private function summary(callable $source): ReviewSummaryData
    {
        /** @var array<int, int> $parNote */
        $parNote = $source()->selectRaw('rating, count(*) as total')->groupBy('rating')->pluck('total', 'rating')->map(fn (mixed $n): int => (int) $n)->all();
        $distribution = [];
        $somme = 0;
        $total = 0;

        foreach ([5, 4, 3, 2, 1] as $note) {
            $nombre = $parNote[$note] ?? 0;
            $distribution[$note] = $nombre;
            $somme += $note * $nombre;
            $total += $nombre;
        }

        return new ReviewSummaryData($total === 0 ? null : round($somme / $total, 1), $total, $distribution);
    }

    /**
     * @return Builder<ListingReview>
     */
    private function ofAgency(string $organizationId): Builder
    {
        return ListingReview::query()
            ->whereIn('listing_id', fn (QueryBuilder $q) => $q->select('id')->from('listings')->where('organization_id', $organizationId)->where('status', ListingStatus::Published->value))
            ->where('status', ReviewStatus::Published->value);
    }

    /**
     * @return Builder<ListingReview>
     */
    private function published(string $listingId): Builder
    {
        return ListingReview::query()->where('listing_id', $listingId)->where('status', ReviewStatus::Published->value);
    }

    /**
     * Les colonnes de tri voyagent en chaîne, la date avec ses microsecondes : sans elles, le curseur sauterait des lignes.
     */
    private static function cursorAfter(ListingReview $avis, ReviewSort $tri): string
    {
        $parametres = ['created_at' => $avis->created_at->format('Y-m-d H:i:s.u'), 'id' => $avis->id];

        if ($tri === ReviewSort::Top) {
            $parametres = ['rating' => (string) $avis->rating, ...$parametres];
        }

        return (new Cursor($parametres))->encode();
    }
}
