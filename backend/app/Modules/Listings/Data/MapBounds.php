<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

final readonly class MapBounds
{
    public function __construct(
        public float $south,
        public float $west,
        public float $north,
        public float $east,
    ) {}

    public function contains(float $latitude, float $longitude): bool
    {
        return $latitude >= $this->south && $latitude <= $this->north && $longitude >= $this->west && $longitude <= $this->east;
    }
}
