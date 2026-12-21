<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Gateways;

use App\Modules\Subscriptions\Data\BillingCheckoutData;
use App\Modules\Subscriptions\Data\BillingEventData;
use App\Modules\Subscriptions\Data\BillingInvoiceData;
use App\Modules\Subscriptions\Data\BillingPriceData;
use App\Modules\Subscriptions\Data\BillingStateData;

interface BillingGateway
{
    public function name(): string;

    public function signatureHeader(): string;

    public function publishableKey(): string;

    public function ensureCustomer(string $organizationId, ?string $existingCustomerId, string $email): string;

    public function startCheckout(string $organizationId, string $customerId, BillingPriceData $price, string $returnUrl, bool $hosted = false): BillingCheckoutData;

    public function hasLiveSubscription(string $customerId): bool;

    public function expireOpenCheckouts(string $customerId): void;

    public function changePrice(string $subscriptionId, BillingPriceData $price): BillingStateData;

    public function setCancelAtPeriodEnd(string $subscriptionId, bool $cancel): BillingStateData;

    public function subscription(string $subscriptionId): BillingStateData;

    /**
     * @return list<BillingInvoiceData>
     */
    public function invoices(string $customerId): array;

    public function portalUrl(string $customerId, string $returnUrl): string;

    public function readWebhook(string $payload, ?string $signature): BillingEventData;
}
