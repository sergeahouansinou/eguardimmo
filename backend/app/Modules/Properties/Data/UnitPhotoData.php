<?php

declare(strict_types=1);

namespace App\Modules\Properties\Data;

final readonly class UnitPhotoData
{
    public function __construct(
        public string $id,
        public ?string $caption,
        public bool $isCover,
        public int $position,
        public string $contentType,
        public int $sizeBytes,
    ) {}
}
