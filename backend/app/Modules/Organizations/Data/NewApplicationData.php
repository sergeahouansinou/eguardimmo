<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Data;

use App\Modules\Organizations\Enums\ApplicationSector;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\VatRegime;

final readonly class NewApplicationData
{
    public function __construct(
        public OrganizationKind $kind,
        public string $firstName,
        public string $lastName,
        public string $name,
        public string $email,
        public ApplicationSector $sector,
        public ?string $sectorOther,
        public string $country,
        public string $siren,
        public ?string $siret,
        public string $phone,
        public string $addressLine1,
        public string $postalCode,
        public string $city,
        public ?string $professionalCardNumber,
        public VatRegime $vatRegime,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function attributes(): array
    {
        return [
            'kind' => $this->kind,
            'first_name' => $this->firstName,
            'last_name' => $this->lastName,
            'name' => $this->name,
            'email' => $this->email,
            'sector' => $this->sector,
            'sector_other' => $this->sectorOther,
            'country' => $this->country,
            'siren' => $this->siren,
            'siret' => $this->siret,
            'phone' => $this->phone,
            'address_line1' => $this->addressLine1,
            'postal_code' => $this->postalCode,
            'city' => $this->city,
            'professional_card_number' => $this->professionalCardNumber,
            'vat_regime' => $this->vatRegime,
        ];
    }
}
