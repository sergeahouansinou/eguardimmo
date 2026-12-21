<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Gateways;

use App\Modules\Subscriptions\Data\BillingCheckoutData;
use App\Modules\Subscriptions\Data\BillingEventData;
use App\Modules\Subscriptions\Data\BillingPriceData;
use App\Modules\Subscriptions\Data\BillingStateData;
use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Shared\Http\ApiProblem;

final class UnavailableBillingGateway implements BillingGateway
{
    public function name(): string
    {
        return 'none';
    }

    public function signatureHeader(): string
    {
        return 'X-Billing-Signature';
    }

    public function publishableKey(): string
    {
        throw $this->indisponible();
    }

    public function ensureCustomer(string $organizationId, ?string $existingCustomerId, string $email): string
    {
        throw $this->indisponible();
    }

    public function hasLiveSubscription(string $customerId): bool
    {
        throw $this->indisponible();
    }

    public function expireOpenCheckouts(string $customerId): void
    {
        throw $this->indisponible();
    }

    public function startCheckout(string $organizationId, string $customerId, BillingPriceData $price, string $returnUrl, bool $hosted = false): BillingCheckoutData
    {
        throw $this->indisponible();
    }

    public function changePrice(string $subscriptionId, BillingPriceData $price): BillingStateData
    {
        throw $this->indisponible();
    }

    public function setCancelAtPeriodEnd(string $subscriptionId, bool $cancel): BillingStateData
    {
        throw $this->indisponible();
    }

    public function subscription(string $subscriptionId): BillingStateData
    {
        throw $this->indisponible();
    }

    public function invoices(string $customerId): array
    {
        throw $this->indisponible();
    }

    public function portalUrl(string $customerId, string $returnUrl): string
    {
        throw $this->indisponible();
    }

    public function readWebhook(string $payload, ?string $signature): BillingEventData
    {
        throw ErrorCode::BillingWebhookSignatureInvalid->problem();
    }

    private function indisponible(): ApiProblem
    {
        return ErrorCode::BillingUnavailable->problem();
    }
}
