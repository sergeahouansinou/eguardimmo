<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class VideoReactionData
{
    public function __construct(
        public bool $active,
        public int $count,
    ) {}
}
