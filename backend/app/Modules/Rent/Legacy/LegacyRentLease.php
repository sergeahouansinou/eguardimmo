<?php

declare(strict_types=1);

namespace App\Modules\Rent\Legacy;

use App\Modules\Leases\Data\LeaseData;
use Money\Currency;

/**
 * Bail repris auquel se rattachent d'anciens avis et paiements.
 */
final readonly class LegacyRentLease
{
    public function __construct(
        public int $legacyId,
        public string $organizationId,
        public LeaseData $lease,
        public Currency $currency,
    ) {}
}
