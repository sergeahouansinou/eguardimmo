<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use Carbon\CarbonImmutable;

final readonly class AgencyViewData
{
    public function __construct(
        public string $ref,
        public string $name,
        public string $legalName,
        public string $siren,
        public ?string $professionalCard,
        public string $addressLine,
        public string $postalCode,
        public string $city,
        public bool $verified,
        public CarbonImmutable $memberSince,
        public ?string $phone,
        public ?string $email,
        public int $listingsCount,
        public int $shortTermCount,
        public int $longTermCount,
        public ?float $ratingAverage,
        public int $ratingCount,
    ) {}
}
