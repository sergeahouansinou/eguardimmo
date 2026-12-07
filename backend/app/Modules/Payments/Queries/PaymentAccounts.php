<?php

declare(strict_types=1);

namespace App\Modules\Payments\Queries;

use App\Modules\Payments\Models\PaymentAccount;
use App\Shared\Tenancy\AcrossOrganizations;

/**
 * Lecture hors contexte d'organisation, pour les notifications du PSP sur un compte connecté.
 */
final readonly class PaymentAccounts
{
    public function byProviderAccount(string $provider, string $accountId): ?PaymentAccount
    {
        return AcrossOrganizations::query(PaymentAccount::class)->where('provider', $provider)->where('provider_account_id', $accountId)->first();
    }
}
