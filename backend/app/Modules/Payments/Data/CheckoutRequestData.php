<?php

declare(strict_types=1);

namespace App\Modules\Payments\Data;

final readonly class CheckoutRequestData
{
    /**
     * @param  int  $amount  unités mineures de $currency
     * @param  int  $applicationFee  commission de la plateforme TTC, dans la même devise ; 0 sans commission
     */
    public function __construct(
        public string $onlinePaymentId,
        public string $connectedAccountId,
        public int $amount,
        public string $currency,
        public string $method,
        public string $returnUrl,
        public int $applicationFee = 0,
    ) {}
}
