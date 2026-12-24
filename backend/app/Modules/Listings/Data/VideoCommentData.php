<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use Carbon\CarbonImmutable;

final readonly class VideoCommentData
{
    public function __construct(
        public string $id,
        public string $authorName,
        public string $initials,
        public string $text,
        public CarbonImmutable $createdAt,
        public ?string $parentId,
        public bool $mine,
    ) {}
}
