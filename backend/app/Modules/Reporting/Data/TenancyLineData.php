<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

/**
 * Ligne de partie d'un bail, sans montant ; `$validTo` est exclu.
 */
final readonly class TenancyLineData
{
    public function __construct(
        public string $leaseId,
        public string $partyId,
        public string $role,
        public string $validFrom,
        public ?string $validTo,
        public ?string $guaranteesPartyId,
    ) {}
}
