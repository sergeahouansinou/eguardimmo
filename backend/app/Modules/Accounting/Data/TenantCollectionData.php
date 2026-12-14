<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class TenantCollectionData
{
    /**
     * Encaissement (net des contrepassations) du compte locataire d'un bail pour un mois ; `unitId` est nul pour une avance.
     *
     * @param  string  $month  Y-m
     */
    public function __construct(
        public string $leaseId,
        public ?string $unitId,
        public string $month,
        public Money $amount,
    ) {}
}
