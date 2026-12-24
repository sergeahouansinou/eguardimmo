<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Listings\Data\ReviewFilters;
use App\Modules\Listings\Data\ReviewPageData;

final readonly class AgencyReviews
{
    public function __construct(
        private PublicAgencies $agences,
        private ListingReviews $avis,
    ) {}

    public function page(string $ref, ReviewFilters $filtres): ReviewPageData
    {
        return $this->avis->agencyPage($this->agences->resolve($ref)->organizationId, $filtres);
    }
}
