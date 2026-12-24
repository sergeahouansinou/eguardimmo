<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class NewVideoData
{
    public function __construct(
        public string $videoPath,
        public ?string $posterPath,
        public ?string $caption,
        public ?int $declaredSeconds,
    ) {}
}
