<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class NewReviewData
{
    public function __construct(
        public int $rating,
        public ?string $comment,
    ) {}
}
