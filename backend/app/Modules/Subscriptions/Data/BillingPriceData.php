<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

use App\Modules\Subscriptions\Enums\BillingInterval;

final readonly class BillingPriceData
{
    /**
     * @param  int  $amount  unités mineures de `$currency`, hors taxes
     */
    public function __construct(
        public string $planVersionId,
        public string $planCode,
        public string $planName,
        public string $currency,
        public int $amount,
        public BillingInterval $interval,
    ) {}

    public function lookupKey(): string
    {
        return "eguardimmo-{$this->planVersionId}-".strtolower($this->currency)."-{$this->interval->value}";
    }
}
