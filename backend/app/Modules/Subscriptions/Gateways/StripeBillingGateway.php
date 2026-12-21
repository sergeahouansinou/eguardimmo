<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Gateways;

use App\Modules\Subscriptions\Data\BillingCheckoutData;
use App\Modules\Subscriptions\Data\BillingEventData;
use App\Modules\Subscriptions\Data\BillingInvoiceData;
use App\Modules\Subscriptions\Data\BillingPriceData;
use App\Modules\Subscriptions\Data\BillingStateData;
use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\BillingState;
use App\Modules\Subscriptions\Enums\ErrorCode;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Money\Currency;
use Money\Money;
use Stripe\Exception\ApiErrorException;
use Stripe\Exception\SignatureVerificationException;
use Stripe\Exception\UnexpectedValueException;
use Stripe\Invoice;
use Stripe\Price;
use Stripe\StripeClient;
use Stripe\StripeObject;
use Stripe\Subscription;
use Stripe\Webhook;

final readonly class StripeBillingGateway implements BillingGateway
{
    private const array SUIVIS = [
        'checkout.session.completed',
        'customer.subscription.created',
        'customer.subscription.updated',
        'customer.subscription.deleted',
        'invoice.paid',
        'invoice.payment_failed',
    ];

    private const array VIVANTS = ['active', 'trialing', 'incomplete', 'past_due', 'unpaid', 'paused'];

    public function __construct(
        private StripeClient $stripe,
        private string $publishable,
        private string $webhookSecret,
        private string $taxCode,
        private string $portalConfiguration = '',
    ) {}

    public function name(): string
    {
        return 'stripe';
    }

    public function signatureHeader(): string
    {
        return 'Stripe-Signature';
    }

    public function publishableKey(): string
    {
        if ($this->publishable === '') {
            throw ErrorCode::BillingUnavailable->problem();
        }

        return $this->publishable;
    }

    public function ensureCustomer(string $organizationId, ?string $existingCustomerId, string $email): string
    {
        if ($existingCustomerId !== null) {
            return $existingCustomerId;
        }

        $client = $this->call(fn () => $this->stripe->customers->create(
            ['email' => $email, 'metadata' => ['organization_id' => $organizationId]],
            ['idempotency_key' => "eguardimmo-billing-customer-{$organizationId}"],
        ));

        return $client->id;
    }

    public function startCheckout(string $organizationId, string $customerId, BillingPriceData $price, string $returnUrl, bool $hosted = false): BillingCheckoutData
    {
        $commune = [
            'mode' => 'subscription',
            'customer' => $customerId,
            'customer_update' => ['address' => 'auto', 'name' => 'auto'],
            'billing_address_collection' => 'required',
            'tax_id_collection' => ['enabled' => true],
            'automatic_tax' => ['enabled' => true],
            'line_items' => [['price' => $this->priceId($price), 'quantity' => 1]],
            'client_reference_id' => $organizationId,
            'subscription_data' => ['metadata' => ['organization_id' => $organizationId]],
        ];
        $retour = $returnUrl.(str_contains($returnUrl, '?') ? '&' : '?').'session_id={CHECKOUT_SESSION_ID}';

        $session = $this->call(fn () => $this->stripe->checkout->sessions->create($hosted
            ? [...$commune, 'ui_mode' => 'hosted_page', 'success_url' => $retour, 'cancel_url' => $returnUrl]
            : [...$commune, 'ui_mode' => 'embedded_page', 'redirect_on_completion' => 'if_required', 'return_url' => $retour]));

        if ($hosted) {
            if (! is_string($session->url) || ! str_starts_with($session->url, 'https://')) {
                throw ErrorCode::BillingProviderError->problem();
            }

            return new BillingCheckoutData($session->id, '', $session->url);
        }

        if (! is_string($session->client_secret) || $session->client_secret === '') {
            throw ErrorCode::BillingProviderError->problem();
        }

        return new BillingCheckoutData($session->id, $session->client_secret);
    }

    public function hasLiveSubscription(string $customerId): bool
    {
        $liste = $this->call(fn () => $this->stripe->subscriptions->all(['customer' => $customerId, 'status' => 'all', 'limit' => 20]));

        foreach ($liste->data as $abonnement) {
            if (in_array($abonnement->status, self::VIVANTS, true)) {
                return true;
            }
        }

        return false;
    }

    public function expireOpenCheckouts(string $customerId): void
    {
        $liste = $this->call(fn () => $this->stripe->checkout->sessions->all(['customer' => $customerId, 'status' => 'open', 'limit' => 20]));

        foreach ($liste->data as $session) {
            $this->call(fn () => $this->stripe->checkout->sessions->expire($session->id));
        }
    }

    public function changePrice(string $subscriptionId, BillingPriceData $price): BillingStateData
    {
        $actuel = $this->retrieve($subscriptionId);
        $element = $actuel->items->data[0] ?? null;

        if ($element === null) {
            throw ErrorCode::BillingProviderError->problem();
        }

        $abonnement = $this->call(fn () => $this->stripe->subscriptions->update($subscriptionId, [
            'items' => [['id' => $element->id, 'price' => $this->priceId($price)]],
            'cancel_at_period_end' => false,
            'proration_behavior' => 'always_invoice',
            'payment_behavior' => 'pending_if_incomplete',
            'expand' => ['items.data.price'],
        ]));

        return $this->state($abonnement);
    }

    public function setCancelAtPeriodEnd(string $subscriptionId, bool $cancel): BillingStateData
    {
        $abonnement = $this->call(fn () => $this->stripe->subscriptions->update($subscriptionId, [
            'cancel_at_period_end' => $cancel,
            'expand' => ['items.data.price'],
        ]));

        return $this->state($abonnement);
    }

    public function subscription(string $subscriptionId): BillingStateData
    {
        return $this->state($this->retrieve($subscriptionId));
    }

    public function invoices(string $customerId): array
    {
        $liste = $this->call(fn () => $this->stripe->invoices->all(['customer' => $customerId, 'limit' => 24]));

        $factures = [];

        foreach ($liste->data as $facture) {
            if ($facture->status === 'draft') {
                continue;
            }

            $factures[] = $this->invoice($facture);
        }

        return $factures;
    }

    public function portalUrl(string $customerId, string $returnUrl): string
    {
        $parametres = ['customer' => $customerId, 'return_url' => $returnUrl];

        if ($this->portalConfiguration !== '') {
            $parametres['configuration'] = $this->portalConfiguration;
        }

        $session = $this->call(fn () => $this->stripe->billingPortal->sessions->create($parametres));

        return $this->https($session->url) ?? throw ErrorCode::BillingProviderError->problem();
    }

    public function readWebhook(string $payload, ?string $signature): BillingEventData
    {
        if ($this->webhookSecret === '' || $signature === null) {
            throw ErrorCode::BillingWebhookSignatureInvalid->problem();
        }

        try {
            $evenement = Webhook::constructEvent($payload, $signature, $this->webhookSecret);
        } catch (SignatureVerificationException|UnexpectedValueException) {
            throw ErrorCode::BillingWebhookSignatureInvalid->problem();
        }

        $type = substr($evenement->type, 0, 60);

        if (! in_array($type, self::SUIVIS, true)) {
            return new BillingEventData($evenement->id, $type, null, null, null);
        }

        $objet = $evenement->data->object;

        return match (true) {
            str_starts_with($type, 'checkout.session.') => new BillingEventData(
                $evenement->id,
                $type,
                $this->texte($objet->subscription ?? null),
                $this->texte($objet->customer ?? null),
                $this->texte($objet->client_reference_id ?? null),
            ),
            str_starts_with($type, 'customer.subscription.') => new BillingEventData($evenement->id, $type, $this->texte($objet->id ?? null), $this->texte($objet->customer ?? null), null),
            default => new BillingEventData($evenement->id, $type, $this->invoiceSubscription($objet), $this->texte($objet->customer ?? null), null),
        };
    }

    private function priceId(BillingPriceData $price): string
    {
        $cle = $price->lookupKey();
        $existants = $this->call(fn () => $this->stripe->prices->all(['lookup_keys' => [$cle], 'active' => true, 'limit' => 1]));
        $existant = $existants->data[0] ?? null;

        if ($existant instanceof Price) {
            if ($existant->unit_amount !== $price->amount || strtoupper($existant->currency) !== $price->currency) {
                Log::error('Prix Stripe différent du plan', ['lookup_key' => $cle]);

                throw ErrorCode::BillingProviderError->problem();
            }

            return $existant->id;
        }

        $cree = $this->call(fn () => $this->stripe->prices->create([
            'currency' => strtolower($price->currency),
            'unit_amount' => $price->amount,
            'recurring' => ['interval' => $price->interval->value],
            'tax_behavior' => 'exclusive',
            'lookup_key' => $cle,
            'product_data' => ['name' => "eGuardImmo {$price->planName}", 'tax_code' => $this->taxCode],
            'metadata' => ['plan_version_id' => $price->planVersionId, 'plan_code' => $price->planCode],
        ], ['idempotency_key' => $cle]));

        return $cree->id;
    }

    private function retrieve(string $subscriptionId): Subscription
    {
        return $this->call(fn () => $this->stripe->subscriptions->retrieve($subscriptionId, ['expand' => ['items.data.price']]));
    }

    private function state(Subscription $abonnement): BillingStateData
    {
        $element = $abonnement->items->data[0] ?? null;
        $prix = $element?->price;
        $version = $prix instanceof Price ? $this->texte($prix->metadata['plan_version_id'] ?? null) : null;
        $periodicite = $prix instanceof Price ? BillingInterval::tryFrom((string) ($prix->recurring->interval ?? '')) : null;
        $organisation = $this->texte($abonnement->metadata['organization_id'] ?? null);

        return new BillingStateData(
            $abonnement->id,
            (string) $this->texte($abonnement->customer),
            $organisation !== null && Str::isUuid($organisation) ? strtolower($organisation) : null,
            match ($abonnement->status) {
                'active', 'trialing' => BillingState::Active,
                'past_due', 'unpaid', 'paused' => BillingState::PastDue,
                'canceled', 'incomplete_expired' => BillingState::Ended,
                default => BillingState::Incomplete,
            },
            $version !== null && Str::isUuid($version) ? strtolower($version) : null,
            $prix instanceof Price ? strtoupper($prix->currency) : null,
            $periodicite,
            (bool) $abonnement->cancel_at_period_end,
            $this->date($element->current_period_start ?? null),
            $this->date($element->current_period_end ?? null),
        );
    }

    private function invoice(Invoice $facture): BillingInvoiceData
    {
        $code = strtoupper($facture->currency);

        if ($code === '') {
            throw ErrorCode::BillingProviderError->problem();
        }

        $devise = new Currency($code);
        $taxes = 0;

        foreach ($facture->total_taxes ?? [] as $taxe) {
            $taxes += (int) ($taxe->amount ?? 0);
        }

        return new BillingInvoiceData(
            $facture->id,
            $this->texte($facture->number),
            CarbonImmutable::createFromTimestampUTC($facture->created),
            new Money($facture->total, $devise),
            new Money($taxes, $devise),
            (string) $facture->status,
            $this->https($facture->invoice_pdf),
            $this->https($facture->hosted_invoice_url),
        );
    }

    private function invoiceSubscription(StripeObject $facture): ?string
    {
        $parent = $facture->parent ?? null;
        $details = $parent->subscription_details ?? null;

        return $this->texte($details->subscription ?? null);
    }

    private function texte(mixed $valeur): ?string
    {
        if ($valeur instanceof StripeObject && isset($valeur->id)) {
            $valeur = $valeur->id;
        }

        return is_string($valeur) && $valeur !== '' ? $valeur : null;
    }

    private function https(mixed $url): ?string
    {
        return is_string($url) && str_starts_with($url, 'https://') ? $url : null;
    }

    private function date(mixed $horodatage): ?CarbonImmutable
    {
        return is_int($horodatage) ? CarbonImmutable::createFromTimestampUTC($horodatage) : null;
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
            Log::error('Appel Stripe Billing en échec', [
                'exception' => $erreur::class,
                'stripe_code' => $erreur->getStripeCode(),
                'http_status' => $erreur->getHttpStatus(),
                'request_id' => $erreur->getRequestId(),
            ]);

            throw ErrorCode::BillingProviderError->problem();
        }
    }
}
