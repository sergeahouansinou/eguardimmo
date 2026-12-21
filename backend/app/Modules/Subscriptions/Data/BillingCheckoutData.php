<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

final readonly class BillingCheckoutData
{
    public function __construct(public string $sessionId, public string $clientSecret, public ?string $url = null) {}
}
