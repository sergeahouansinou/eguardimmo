<?php

declare(strict_types=1);

namespace App\Modules\Listings\Actions;

use App\Modules\Listings\Data\NewReviewData;
use App\Modules\Listings\Data\ReviewViewData;
use App\Modules\Listings\Enums\ErrorCode;
use App\Modules\Listings\Enums\ReviewStatus;
use App\Modules\Listings\Models\ListingReview;
use App\Modules\Listings\PublicApi\StayVerifier;
use App\Modules\Listings\Queries\ListingReviews;
use App\Modules\Listings\Queries\OrganizationMembers;
use App\Modules\Listings\Queries\PublicListings;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class SubmitReview
{
    public function __construct(
        private PublicListings $annonces,
        private ListingReviews $avis,
        private OrganizationMembers $membres,
        private StayVerifier $sejours,
    ) {}

    /**
     * Statut et séjour vérifié sont décidés ici : un séjour terminé publie l'avis, sans séjour il attend la modération.
     */
    public function handle(string $userId, string $ref, NewReviewData $donnees): ReviewViewData
    {
        $annonce = $this->annonces->published($ref);

        if ($this->membres->includes($userId, $annonce->organization_id)) {
            throw ErrorCode::ReviewForbidden->problem();
        }

        if (ListingReview::query()->where('listing_id', $annonce->id)->where('user_id', $userId)->exists()) {
            throw ErrorCode::ReviewAlreadySubmitted->problem();
        }

        $sejour = $this->sejours->hasCompletedStay($userId, $annonce->id);

        try {
            $avis = ListingReview::query()->create([
                'listing_id' => $annonce->id,
                'user_id' => $userId,
                'rating' => $donnees->rating,
                'comment' => $donnees->comment,
                'status' => $sejour ? ReviewStatus::Published : ReviewStatus::Pending,
                'verified_stay' => $sejour,
            ]);
        } catch (UniqueConstraintViolationException) {
            throw ErrorCode::ReviewAlreadySubmitted->problem();
        }

        return $this->avis->views([$avis->refresh()])[0];
    }
}
