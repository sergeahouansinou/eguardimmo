<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use Carbon\CarbonImmutable;
use Illuminate\Support\Str;

/**
 * Projection publique d'une agence listée. `organizationId` sert aux modules appelants à relier leurs données ; il ne se sérialise jamais.
 */
final readonly class PublicAgencyData
{
    public function __construct(
        public string $organizationId,
        public string $ref,
        public string $name,
        public string $legalName,
        public string $siren,
        public ?string $professionalCard,
        public string $addressLine,
        public string $postalCode,
        public string $city,
        public string $country,
        public bool $verified,
        public CarbonImmutable $memberSince,
        public ?string $phone,
        public ?string $email,
    ) {}

    public function sortKey(): string
    {
        return mb_strtolower(Str::ascii($this->name)).'|'.$this->ref;
    }
}
