<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Data\BillingStateData;
use App\Modules\Subscriptions\Enums\BillingState;
use App\Modules\Subscriptions\Enums\SubscriptionStatus;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\PlanVersion;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\Plans;
use App\Modules\Subscriptions\Queries\SubscriptionRecords;
use App\Shared\Audit\RecordAudit;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

final readonly class SyncBillingState
{
    public function __construct(
        private SubscriptionRecords $abonnements,
        private Plans $plans,
        private CurrentOrganization $contexte,
        private RecordAudit $audit,
        private BillingGateway $passerelle,
    ) {}

    /**
     * Recopie l'état d'un abonnement relu chez le prestataire. Un état qui ne désigne pas sans ambiguïté l'organisation du client est
     * journalisé et ignoré : rien n'est deviné.
     */
    public function handle(string $provider, BillingStateData $etat, ?string $expectedOrganizationId = null): ?Subscription
    {
        $local = $this->abonnements->byProviderSubscription($provider, $etat->subscriptionId)
            ?? $this->abonnements->byProviderCustomer($provider, $etat->customerId);

        if ($local === null) {
            Log::warning('Abonnement du prestataire sans organisation connue', ['provider' => $provider, 'subscription' => $etat->subscriptionId]);

            return null;
        }

        if (! $this->memeOrganisation($local, $provider, $etat, $expectedOrganizationId)) {
            return null;
        }

        return $this->contexte->run($local->organization_id, fn (): Subscription => DB::transaction(fn (): Subscription => $this->appliquer($local->id, $provider, $etat->subscriptionId, $expectedOrganizationId)));
    }

    private function memeOrganisation(Subscription $local, string $provider, BillingStateData $etat, ?string $expectedOrganizationId): bool
    {
        foreach ([$etat->organizationId, $expectedOrganizationId] as $organisation) {
            if ($organisation !== null && $organisation !== $local->organization_id) {
                Log::error('Abonnement du prestataire rattaché à une autre organisation', ['provider' => $provider, 'subscription' => $etat->subscriptionId]);

                return false;
            }
        }

        return true;
    }

    /**
     * L'état est relu chez le prestataire une fois le verrou pris : deux synchronisations concurrentes ne peuvent pas appliquer un état
     * périmé après un plus récent (un abonnement résilié réactivé par une lecture antérieure).
     */
    private function appliquer(string $id, string $provider, string $subscriptionId, ?string $expectedOrganizationId): Subscription
    {
        $abonnement = Subscription::query()->lockForUpdate()->findOrFail($id);
        $etat = $this->passerelle->subscription($subscriptionId);

        if (! $this->memeOrganisation($abonnement, $provider, $etat, $expectedOrganizationId)) {
            return $abonnement;
        }

        $autre = $abonnement->provider_subscription_id !== null && $abonnement->provider_subscription_id !== $etat->subscriptionId;

        if ($autre) {
            if ($etat->state !== BillingState::Ended) {
                Log::critical('Second abonnement payant pour une organisation', ['provider' => $provider, 'subscription' => $etat->subscriptionId]);
                $this->audit->handle('subscriptions.billing.duplicate_subscription', metadata: ['provider' => $provider, 'subscription' => $etat->subscriptionId], subject: $abonnement);
            }

            return $abonnement;
        }

        return match ($etat->state) {
            BillingState::Incomplete => $abonnement,
            BillingState::Ended => $this->terminer($abonnement, $etat),
            BillingState::Active, BillingState::PastDue => $this->activer($abonnement, $provider, $etat),
        };
    }

    private function terminer(Subscription $abonnement, BillingStateData $etat): Subscription
    {
        if ($abonnement->provider_subscription_id === null) {
            return $abonnement;
        }

        $gratuit = $this->plans->latestPublished(StartTrial::PLAN_DE_DEPART);

        $abonnement->forceFill([
            'status' => SubscriptionStatus::Free,
            'plan_version_id' => $gratuit->id ?? $abonnement->plan_version_id,
            'provider_subscription_id' => null,
            'billing_interval' => null,
            'cancel_at_period_end' => false,
            'current_period_start' => null,
            'current_period_end' => null,
        ])->save();

        $this->audit->handle('subscriptions.billing.ended', metadata: ['subscription' => $etat->subscriptionId], subject: $abonnement);

        return $abonnement;
    }

    private function activer(Subscription $abonnement, string $provider, BillingStateData $etat): Subscription
    {
        $version = $etat->planVersionId === null ? null : PlanVersion::query()->find($etat->planVersionId);

        if ($version === null || $etat->currency !== $abonnement->currency) {
            Log::error('Abonnement du prestataire sur un prix inconnu', ['provider' => $provider, 'subscription' => $etat->subscriptionId]);

            return $abonnement;
        }

        $statut = match (true) {
            $etat->state === BillingState::PastDue => SubscriptionStatus::PastDue,
            $etat->cancelAtPeriodEnd => SubscriptionStatus::Cancelling,
            default => SubscriptionStatus::Active,
        };

        $abonnement->forceFill([
            'status' => $statut,
            'plan_version_id' => $version->id,
            'trial_ends_at' => null,
            'billing_interval' => $etat->interval,
            'cancel_at_period_end' => $etat->cancelAtPeriodEnd,
            'current_period_start' => $etat->periodStart,
            'current_period_end' => $etat->periodEnd,
            'billing_provider' => $provider,
            'provider_customer_id' => $abonnement->provider_customer_id ?? $etat->customerId,
            'provider_subscription_id' => $etat->subscriptionId,
        ]);

        if ($abonnement->isDirty()) {
            $avant = ['status' => $abonnement->getOriginal('status')?->value, 'plan_version_id' => $abonnement->getOriginal('plan_version_id')];
            $abonnement->save();
            $this->audit->handle('subscriptions.billing.synced', metadata: [
                'before' => $avant,
                'status' => $statut->value,
                'plan_version_id' => $version->id,
                'interval' => $etat->interval?->value,
            ], subject: $abonnement);
        }

        return $abonnement;
    }
}
