<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class VideoCounts
{
    public function __construct(
        public int $likes = 0,
        public int $comments = 0,
        public int $saves = 0,
        public int $shares = 0,
    ) {}
}
