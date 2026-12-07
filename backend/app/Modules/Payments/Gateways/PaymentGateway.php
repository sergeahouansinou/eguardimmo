<?php

declare(strict_types=1);

namespace App\Modules\Payments\Gateways;

use App\Modules\Payments\Data\CheckoutRequestData;
use App\Modules\Payments\Data\CheckoutSessionData;
use App\Modules\Payments\Data\ConnectedAccountData;
use App\Modules\Payments\Data\GatewayEventData;
use App\Modules\Payments\Data\GatewayPaymentStateData;
use App\Modules\Payments\Data\PaymentFeesData;

/**
 * Contrat du fournisseur de paiement (ADR 0036, ADR 0043) : deux implémentations réelles, Stripe et `FakeGateway` (développement, tests).
 * eGuardImmo ne détient jamais les fonds : chaque organisation a son compte connecté chez le PSP, qui porte chaque paiement.
 */
interface PaymentGateway
{
    public function name(): string;

    /**
     * En-tête HTTP qui porte la signature des notifications du fournisseur.
     */
    public function signatureHeader(): string;

    /**
     * Ouvre le compte connecté de l'organisation (au premier appel) ou relit celui qui existe ; KYB par le PSP.
     * ApiProblem 409 `payment_country_unsupported` si le PSP n'accepte pas de commerçant dans ce pays.
     */
    public function onboard(string $organizationId, ?string $existingAccountId, string $country): ConnectedAccountData;

    /**
     * Intention de paiement sur le compte connecté : page hébergée ou fenêtre de paiement du PSP, jamais de donnée de carte chez nous.
     */
    public function createCheckout(CheckoutRequestData $request): CheckoutSessionData;

    public function cancel(string $providerReference, ?string $connectedAccountId): void;

    public function fetch(string $providerReference, ?string $connectedAccountId): ?GatewayPaymentStateData;

    /**
     * Frais retenus sur un paiement réussi ; nul tant que le PSP ne les a pas arrêtés.
     */
    public function fees(string $providerReference, ?string $connectedAccountId): ?PaymentFeesData;

    /**
     * Vérifie la signature sur le corps brut (ApiProblem 401 `webhook_signature_invalid` sinon) puis lit l'événement.
     */
    public function readWebhook(string $rawBody, ?string $signature): GatewayEventData;
}
