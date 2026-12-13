<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\PurchasablePlans;
use App\Modules\Subscriptions\Support\BillingCurrencies;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class ChangeSubscriptionPlan
{
    public function __construct(
        private BillingGateway $passerelle,
        private PurchasablePlans $plans,
        private SyncBillingState $synchroniser,
        private CurrentOrganization $organisation,
        private RecordAudit $audit,
        private BillingCurrencies $devises,
    ) {}

    /**
     * Changement immédiat et proratisé ; si le paiement du prorata échoue, le prestataire garde l'ancienne formule.
     */
    public function handle(string $planCode, BillingInterval $interval): Subscription
    {
        $abonnement = Subscription::query()->first() ?? throw ErrorCode::SubscriptionNotFound->problem();

        $chezLePrestataire = $abonnement->provider_subscription_id;

        if (! $abonnement->isPaid() || $abonnement->status === SubscriptionStatus::PastDue || $chezLePrestataire === null) {
            throw ErrorCode::SubscriptionNotPaid->problem();
        }

        $this->devises->ensurePayable($abonnement);
        $prix = $this->plans->price($planCode, $abonnement->currency, $interval);
        $etat = $this->passerelle->changePrice($chezLePrestataire, $prix);
        $this->audit->handle('subscriptions.billing.plan_change_requested', metadata: ['plan' => $prix->planCode, 'interval' => $interval->value], subject: $abonnement);

        return $this->synchroniser->handle($this->passerelle->name(), $etat, $this->organisation->id()) ?? $abonnement;
    }
}
