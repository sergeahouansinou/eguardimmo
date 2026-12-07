<?php

declare(strict_types=1);

namespace App\Modules\Payments\Data;

use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Enums\PaymentAccountStatus;

/**
 * Événement d'un fournisseur dont la signature est vérifiée ; `status` est nul pour un type que la plateforme ignore. `connectedAccountId`
 * nomme le compte connecté qui a émis l'événement ; `accountStatus` n'est posé que pour un changement d'état de ce compte.
 */
final readonly class GatewayEventData
{
    public function __construct(
        public string $eventId,
        public string $type,
        public ?string $providerReference,
        public ?OnlinePaymentStatus $status,
        public ?int $amount,
        public ?string $currency,
        public ?string $failureCode,
        public ?string $connectedAccountId = null,
        public ?PaymentAccountStatus $accountStatus = null,
    ) {}
}
