<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Data;

/**
 * Ce que l'agence ajoute à une demande de séjour : le voyageur qu'elle renseigne et, si elle le souhaite, un prix par nuit négocié.
 */
final readonly class AgencyStayData
{
    public function __construct(
        public string $firstName,
        public string $lastName,
        public string $email,
        public ?string $phone,
        public ?string $notes,
        public ?int $nightlyMinor,
    ) {}
}
