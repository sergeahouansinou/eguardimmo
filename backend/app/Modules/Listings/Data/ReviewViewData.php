<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ReviewStatus;
use Carbon\CarbonImmutable;

final readonly class ReviewViewData
{
    public function __construct(
        public string $id,
        public string $authorName,
        public int $rating,
        public ?string $comment,
        public bool $verifiedStay,
        public ReviewStatus $status,
        public CarbonImmutable $createdAt,
    ) {}
}
