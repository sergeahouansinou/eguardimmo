<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\BillingState;
use Carbon\CarbonImmutable;

final readonly class BillingStateData
{
    public function __construct(
        public string $subscriptionId,
        public string $customerId,
        public ?string $organizationId,
        public BillingState $state,
        public ?string $planVersionId,
        public ?string $currency,
        public ?BillingInterval $interval,
        public bool $cancelAtPeriodEnd,
        public ?CarbonImmutable $periodStart,
        public ?CarbonImmutable $periodEnd,
    ) {}
}
