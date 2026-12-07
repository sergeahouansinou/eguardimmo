<?php

declare(strict_types=1);

namespace App\Modules\Payments\Data;

/**
 * Frais réellement retenus sur un paiement réussi, lus au PSP, en unités mineures de la devise du paiement.
 */
final readonly class PaymentFeesData
{
    public function __construct(
        public int $providerFee,
        public int $applicationFee,
        public int $netAmount,
    ) {}
}
