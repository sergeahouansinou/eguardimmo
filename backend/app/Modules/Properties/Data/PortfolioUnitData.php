<?php

declare(strict_types=1);

namespace App\Modules\Properties\Data;

final readonly class PortfolioUnitData
{
    /**
     * @param  array<string, mixed>  $characteristics
     */
    public function __construct(
        public UnitData $unit,
        public string $unitTypeLabel,
        public array $characteristics,
        public ?string $coverPhotoId,
        public int $photoCount,
    ) {}
}
