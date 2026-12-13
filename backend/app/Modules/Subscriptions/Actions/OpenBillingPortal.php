<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\Subscription;
use App\Shared\Audit\RecordAudit;

final readonly class OpenBillingPortal
{
    public function __construct(private BillingGateway $passerelle, private RecordAudit $audit) {}

    public function handle(): string
    {
        $abonnement = Subscription::query()->first() ?? throw ErrorCode::SubscriptionNotFound->problem();

        if ($abonnement->provider_customer_id === null || $abonnement->billing_provider !== $this->passerelle->name()) {
            throw ErrorCode::SubscriptionNotPaid->problem();
        }

        $url = $this->passerelle->portalUrl($abonnement->provider_customer_id, (string) config('subscriptions.billing.return_url'));
        $this->audit->handle('subscriptions.billing.portal_opened', subject: $abonnement);

        return $url;
    }
}
