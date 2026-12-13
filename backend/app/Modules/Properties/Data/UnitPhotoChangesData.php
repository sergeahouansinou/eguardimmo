<?php

declare(strict_types=1);

namespace App\Modules\Properties\Data;

final readonly class UnitPhotoChangesData
{
    public function __construct(
        public bool $setsCaption,
        public ?string $caption,
        public bool $makesCover,
    ) {}
}
