<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\Subscription;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;

final readonly class SetSubscriptionRenewal
{
    public function __construct(
        private BillingGateway $passerelle,
        private SyncBillingState $synchroniser,
        private CurrentOrganization $organisation,
        private RecordAudit $audit,
    ) {}

    /**
     * Résilier = arrêter le renouvellement : la formule reste acquise jusqu'à la fin de la période payée, puis l'organisation repasse
     * au plan Gratuit sans perte de données.
     */
    public function handle(bool $renew): Subscription
    {
        $abonnement = Subscription::query()->first() ?? throw ErrorCode::SubscriptionNotFound->problem();
        $attendu = $renew ? $abonnement->status === SubscriptionStatus::Cancelling : $abonnement->status !== SubscriptionStatus::Cancelling;

        if (! $abonnement->isPaid() || $abonnement->provider_subscription_id === null || ! $attendu) {
            throw ErrorCode::SubscriptionNotPaid->problem();
        }

        $etat = $this->passerelle->setCancelAtPeriodEnd($abonnement->provider_subscription_id, ! $renew);
        $this->audit->handle($renew ? 'subscriptions.billing.resumed' : 'subscriptions.billing.cancelled', subject: $abonnement);

        return $this->synchroniser->handle($this->passerelle->name(), $etat, $this->organisation->id()) ?? $abonnement;
    }
}
