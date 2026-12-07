<?php

declare(strict_types=1);

namespace App\Modules\Payments\Gateways;

use App\Modules\Payments\Data\CheckoutRequestData;
use App\Modules\Payments\Data\CheckoutSessionData;
use App\Modules\Payments\Data\ConnectedAccountData;
use App\Modules\Payments\Data\GatewayEventData;
use App\Modules\Payments\Data\GatewayPaymentStateData;
use App\Modules\Payments\Data\PaymentFeesData;
use App\Modules\Payments\Enums\ErrorCode;
use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Enums\PaymentAccountStatus;
use Closure;
use Illuminate\Support\Facades\Log;
use Stripe\Account;
use Stripe\BalanceTransaction;
use Stripe\Charge;
use Stripe\Exception\ApiErrorException;
use Stripe\Exception\InvalidRequestException;
use Stripe\Exception\SignatureVerificationException;
use Stripe\Exception\UnexpectedValueException;
use Stripe\PaymentIntent;
use Stripe\StripeClient;
use Stripe\Webhook;

/**
 * Stripe Connect (ADR 0043) : comptes connectés au comportement « Standard » (l'organisation est le commerçant, paie ses frais et porte
 * ses pertes), paiements directs sur le compte connecté avec la commission de la plateforme, fenêtre de paiement du SDK mobile.
 */
final readonly class StripeGateway implements PaymentGateway
{
    public const string SIGNATURE_HEADER = 'Stripe-Signature';

    /**
     * @param  list<string>  $countries  pays du siège acceptés par Stripe comme commerçant
     */
    public function __construct(
        private StripeClient $stripe,
        private string $webhookSecret,
        private string $onboardingReturnUrl,
        private string $onboardingRefreshUrl,
        private array $countries,
    ) {}

    public function name(): string
    {
        return 'stripe';
    }

    public function signatureHeader(): string
    {
        return self::SIGNATURE_HEADER;
    }

    public function onboard(string $organizationId, ?string $existingAccountId, string $country): ConnectedAccountData
    {
        $pays = strtoupper($country);

        if (! in_array($pays, $this->countries, true)) {
            throw ErrorCode::PaymentCountryUnsupported->problem();
        }

        $compte = $this->call(fn (): Account => $existingAccountId === null
            ? $this->stripe->accounts->create([
                'country' => $pays,
                'controller' => [
                    'fees' => ['payer' => 'account'],
                    'losses' => ['payments' => 'stripe'],
                    'requirement_collection' => 'stripe',
                    'stripe_dashboard' => ['type' => 'full'],
                ],
                'metadata' => ['organization_id' => $organizationId],
            ], ['idempotency_key' => 'eguardimmo-account-'.$organizationId])
            : $this->stripe->accounts->retrieve($existingAccountId));

        $pret = self::accountStatus($compte) === PaymentAccountStatus::Ready;
        $lien = $pret ? null : $this->call(fn (): string => $this->stripe->accountLinks->create([
            'account' => $compte->id,
            'refresh_url' => $this->onboardingRefreshUrl,
            'return_url' => $this->onboardingReturnUrl,
            'type' => 'account_onboarding',
        ])->url);

        return new ConnectedAccountData($compte->id, $pret, $lien);
    }

    public function createCheckout(CheckoutRequestData $request): CheckoutSessionData
    {
        $parametres = [
            'amount' => $request->amount,
            'currency' => strtolower($request->currency),
            'allowed_payment_method_types' => [$request->method === 'direct_debit' ? 'sepa_debit' : 'card'],
            'metadata' => ['online_payment_id' => $request->onlinePaymentId],
        ];

        if ($request->applicationFee > 0) {
            $parametres['application_fee_amount'] = $request->applicationFee;
        }

        $intention = $this->call(fn (): PaymentIntent => $this->stripe->paymentIntents->create($parametres, [
            'stripe_account' => $request->connectedAccountId,
            'idempotency_key' => 'eguardimmo-payment-'.$request->onlinePaymentId,
        ]));

        return new CheckoutSessionData($intention->id, null, $intention->client_secret);
    }

    /**
     * Une intention déjà annulée chez Stripe est acquittée ; une intention qui a déjà abouti ou est en cours n'est pas annulable.
     */
    public function cancel(string $providerReference, ?string $connectedAccountId): void
    {
        try {
            $this->stripe->paymentIntents->cancel($providerReference, [], $this->on($connectedAccountId));
        } catch (InvalidRequestException $erreur) {
            if ($erreur->getStripeCode() !== 'payment_intent_unexpected_state') {
                $this->fail($erreur);
            }

            $etat = $this->fetch($providerReference, $connectedAccountId);

            if ($etat?->status !== OnlinePaymentStatus::Cancelled) {
                throw ErrorCode::PaymentNotCancellable->problem();
            }
        } catch (ApiErrorException $erreur) {
            $this->fail($erreur);
        }
    }

    public function fetch(string $providerReference, ?string $connectedAccountId): ?GatewayPaymentStateData
    {
        try {
            $intention = $this->stripe->paymentIntents->retrieve($providerReference, [], $this->on($connectedAccountId));
        } catch (InvalidRequestException $erreur) {
            if ($erreur->getStripeCode() === 'resource_missing') {
                return null;
            }

            $this->fail($erreur);
        } catch (ApiErrorException $erreur) {
            $this->fail($erreur);
        }

        return new GatewayPaymentStateData(self::intentStatus($intention->status), (int) $intention->amount_received, strtoupper($intention->currency));
    }

    public function fees(string $providerReference, ?string $connectedAccountId): ?PaymentFeesData
    {
        $intention = $this->call(fn (): PaymentIntent => $this->stripe->paymentIntents->retrieve($providerReference, ['expand' => ['latest_charge.balance_transaction']], $this->on($connectedAccountId)));
        $charge = $intention->latest_charge;
        $mouvement = $charge instanceof Charge ? $charge->balance_transaction : null;

        if ($intention->status !== PaymentIntent::STATUS_SUCCEEDED || ! $mouvement instanceof BalanceTransaction) {
            return null;
        }

        if (strtoupper($mouvement->currency) !== strtoupper($intention->currency)) {
            Log::critical('Frais Stripe dans une autre devise que le paiement : non enregistrés', ['provider_reference' => $providerReference, 'currency' => $mouvement->currency]);

            return null;
        }

        $commission = 0;
        $frais = 0;

        foreach ($mouvement->fee_details as $ligne) {
            if ($ligne->type === 'application_fee') {
                $commission += (int) $ligne->amount;
            } else {
                $frais += (int) $ligne->amount;
            }
        }

        return new PaymentFeesData($frais, $commission, (int) $mouvement->net);
    }

    /**
     * Un événement de paiement n'est lu que s'il vient d'un compte connecté : les paiements directs n'existent que là. Un refus de carte
     * laisse l'intention ouverte (le locataire peut essayer une autre carte dans la même fenêtre) ; l'échec d'un prélèvement est définitif.
     * L'état d'un compte est relu chez Stripe : les notifications n'arrivent pas forcément dans l'ordre.
     */
    public function readWebhook(string $rawBody, ?string $signature): GatewayEventData
    {
        if ($this->webhookSecret === '' || $signature === null) {
            throw ErrorCode::WebhookSignatureInvalid->problem();
        }

        try {
            $evenement = Webhook::constructEvent($rawBody, $signature, $this->webhookSecret);
        } catch (SignatureVerificationException|UnexpectedValueException) {
            throw ErrorCode::WebhookSignatureInvalid->problem();
        }

        $compte = isset($evenement->account) ? $evenement->account : null;
        $objet = $evenement->data->object;
        $type = substr($evenement->type, 0, 60);

        if ($objet instanceof Account) {
            $etat = $evenement->type === 'account.updated'
                ? self::accountStatus($this->call(fn (): Account => $this->stripe->accounts->retrieve($objet->id)))
                : null;

            return new GatewayEventData($evenement->id, $type, null, null, null, null, null, $objet->id, $etat);
        }

        if (! $objet instanceof PaymentIntent || $compte === null) {
            return new GatewayEventData($evenement->id, $type, null, null, null, null, null, $compte);
        }

        $statut = match ($evenement->type) {
            'payment_intent.processing' => OnlinePaymentStatus::Processing,
            'payment_intent.succeeded' => OnlinePaymentStatus::Succeeded,
            'payment_intent.canceled' => OnlinePaymentStatus::Cancelled,
            'payment_intent.payment_failed' => self::failedMethod($objet) === 'card' ? null : OnlinePaymentStatus::Failed,
            default => null,
        };
        $code = self::failureCode($objet);

        return new GatewayEventData(
            $evenement->id,
            $type,
            $objet->id,
            $statut,
            $statut === OnlinePaymentStatus::Succeeded ? (int) $objet->amount_received : null,
            strtoupper($objet->currency),
            is_string($code) ? substr($code, 0, 60) : null,
            $compte,
        );
    }

    private static function failedMethod(PaymentIntent $intention): ?string
    {
        $erreur = $intention->last_payment_error;

        return match (true) {
            $erreur === null => null,
            isset($erreur->payment_method_type) => $erreur->payment_method_type,
            isset($erreur->payment_method) => $erreur->payment_method->type,
            default => null,
        };
    }

    private static function failureCode(PaymentIntent $intention): ?string
    {
        $erreur = $intention->last_payment_error;

        return match (true) {
            $erreur === null => null,
            isset($erreur->decline_code) => $erreur->decline_code,
            isset($erreur->code) => $erreur->code,
            default => null,
        };
    }

    /**
     * Les paiements directs n'existent que sur le compte connecté : sans lui, l'appel viserait le compte de la plateforme.
     *
     * @return array{stripe_account: string}
     */
    private function on(?string $compte): array
    {
        if ($compte === null) {
            Log::critical('Appel Stripe sans compte connecté : refusé');

            throw ErrorCode::PaymentProviderUnavailable->problem();
        }

        return ['stripe_account' => $compte];
    }

    private static function accountStatus(Account $compte): PaymentAccountStatus
    {
        return match (true) {
            $compte->charges_enabled && $compte->payouts_enabled => PaymentAccountStatus::Ready,
            $compte->details_submitted => PaymentAccountStatus::Restricted,
            default => PaymentAccountStatus::Pending,
        };
    }

    private static function intentStatus(string $statut): OnlinePaymentStatus
    {
        return match ($statut) {
            PaymentIntent::STATUS_PROCESSING => OnlinePaymentStatus::Processing,
            PaymentIntent::STATUS_SUCCEEDED => OnlinePaymentStatus::Succeeded,
            PaymentIntent::STATUS_CANCELED => OnlinePaymentStatus::Cancelled,
            default => OnlinePaymentStatus::Pending,
        };
    }

    /**
     * @template T
     *
     * @param  Closure(): T  $appel
     * @return T
     */
    private function call(Closure $appel): mixed
    {
        try {
            return $appel();
        } catch (ApiErrorException $erreur) {
            $this->fail($erreur);
        }
    }

    /**
     * Toute réponse d'erreur de Stripe est journalisée (type, code, statut, identifiant de requête, sans donnée personnelle) puis rendue
     * en 503 : rien n'est écrit chez nous.
     */
    private function fail(ApiErrorException $erreur): never
    {
        Log::error('Appel Stripe en échec', [
            'exception' => $erreur::class,
            'stripe_code' => $erreur->getStripeCode(),
            'http_status' => $erreur->getHttpStatus(),
            'request_id' => $erreur->getRequestId(),
        ]);

        throw ErrorCode::PaymentProviderUnavailable->problem();
    }
}
