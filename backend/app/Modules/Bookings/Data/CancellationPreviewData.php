<?php

declare(strict_types=1);

namespace App\Modules\Bookings\Data;

use App\Modules\Listings\Enums\CancellationPolicy;

/**
 * Ce que rapporterait une annulation décidée aujourd'hui : même calcul que l'annulation elle-même.
 */
final readonly class CancellationPreviewData
{
    public function __construct(
        public CancellationPolicy $policy,
        public bool $cancellable,
        public int $daysUntilArrival,
        public int $refundPercent,
        public int $refundMinor,
    ) {}
}
