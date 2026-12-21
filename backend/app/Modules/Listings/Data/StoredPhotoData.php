<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class StoredPhotoData
{
    public function __construct(
        public string $content,
        public string $type,
    ) {}
}
