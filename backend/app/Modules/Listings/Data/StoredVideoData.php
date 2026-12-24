<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class StoredVideoData
{
    public function __construct(
        public string $path,
        public int $size,
        public string $type,
    ) {}
}
