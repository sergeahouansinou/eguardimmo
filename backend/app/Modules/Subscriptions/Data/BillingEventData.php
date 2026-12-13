<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

final readonly class BillingEventData
{
    public function __construct(
        public string $eventId,
        public string $type,
        public ?string $subscriptionId,
        public ?string $customerId,
        public ?string $checkoutOrganizationId,
    ) {}
}
