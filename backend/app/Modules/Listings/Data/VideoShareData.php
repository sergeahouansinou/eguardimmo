<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class VideoShareData
{
    public function __construct(
        public string $url,
        public int $shares,
    ) {}
}
