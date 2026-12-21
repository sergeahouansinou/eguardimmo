<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Data\BillingCheckoutData;
use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\PurchasablePlans;
use App\Modules\Subscriptions\Support\BillingCurrencies;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

final readonly class StartSubscriptionCheckout
{
    public function __construct(
        private BillingGateway $passerelle,
        private PurchasablePlans $plans,
        private CurrentOrganization $organisation,
        private BillingCurrencies $devises,
        private RecordAudit $audit,
    ) {}

    /**
     * Ouvre une session de paiement pour une première formule payante. L'abonnement local ne change qu'à réception du webhook.
     */
    public function handle(string $email, string $planCode, BillingInterval $interval, bool $hosted = false): BillingCheckoutData
    {
        $abonnement = Subscription::query()->first() ?? throw ErrorCode::SubscriptionNotFound->problem();

        if ($abonnement->isPaid()) {
            throw ErrorCode::SubscriptionAlreadyPaid->problem();
        }

        $this->devises->ensurePayable($abonnement);
        $retour = $this->urlDeRetour();
        $prix = $this->plans->price($planCode, $abonnement->currency, $interval);
        $organisation = $this->organisation->id();
        $client = $this->passerelle->ensureCustomer($organisation, $abonnement->provider_customer_id, $email);

        DB::transaction(function () use ($client): void {
            $verrouille = Subscription::query()->lockForUpdate()->firstOrFail();

            if ($verrouille->provider_customer_id === null) {
                $verrouille->forceFill(['billing_provider' => $this->passerelle->name(), 'provider_customer_id' => $client])->save();
            }
        });

        $session = DB::transaction(function () use ($organisation, $client, $prix, $retour, $hosted): BillingCheckoutData {
            Subscription::query()->lockForUpdate()->firstOrFail();
            $this->passerelle->expireOpenCheckouts($client);

            if ($this->passerelle->hasLiveSubscription($client)) {
                throw ErrorCode::SubscriptionAlreadyPaid->problem();
            }

            return $this->passerelle->startCheckout($organisation, $client, $prix, $retour, $hosted);
        });
        $this->audit->handle('subscriptions.billing.checkout_started', metadata: ['plan' => $prix->planCode, 'interval' => $interval->value, 'hosted' => $hosted], subject: $abonnement);

        return $session;
    }

    private function urlDeRetour(): string
    {
        $url = (string) config('subscriptions.billing.return_url');

        if (app()->isProduction() && ! str_starts_with($url, 'https://')) {
            Log::error('SUBSCRIPTIONS_BILLING_RETURN_URL doit être en https:// en production');

            throw ErrorCode::BillingUnavailable->problem();
        }

        return $url;
    }
}
