<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ReviewSort;

final readonly class ReviewFilters
{
    /**
     * @param  int|null  $rating  5 ou 4 : cette note ; 3 : trois étoiles et moins
     */
    public function __construct(
        public ?int $rating,
        public ReviewSort $sort,
        public int $perPage,
        public ?string $cursor,
    ) {}
}
