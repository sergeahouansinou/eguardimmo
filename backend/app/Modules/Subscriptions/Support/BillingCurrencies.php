<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Support;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Models\Subscription;

final readonly class BillingCurrencies
{
    public function __construct(private OrganizationDirectory $organisations) {}

    public function payable(Subscription $abonnement): bool
    {
        $ouvertes = array_map(strtoupper(...), array_map(strval(...), (array) config('subscriptions.billing.currencies')));

        return in_array($abonnement->currency, $ouvertes, true) && $abonnement->currency === $this->organisations->currency()->getCode();
    }

    public function ensurePayable(Subscription $abonnement): void
    {
        if (! $this->payable($abonnement)) {
            throw ErrorCode::BillingCurrencyUnsupported->problem();
        }
    }
}
