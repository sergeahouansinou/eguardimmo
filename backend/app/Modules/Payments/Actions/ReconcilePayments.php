<?php

declare(strict_types=1);

namespace App\Modules\Payments\Actions;

use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Events\PaymentConfirmed;
use App\Modules\Payments\Gateways\PaymentGateway;
use App\Modules\Payments\Models\OnlinePayment;
use App\Modules\Payments\Queries\OnlinePayments;
use App\Modules\Rent\PublicApi\RentLedger;
use App\Shared\Http\ApiProblem;
use App\Shared\Tenancy\CurrentOrganization;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Log;

final readonly class ReconcilePayments
{
    public function __construct(
        private PaymentGateway $passerelle,
        private OnlinePayments $paiements,
        private ApplyOnlinePaymentStatus $statut,
        private RentLedger $loyers,
        private CurrentOrganization $contexte,
        private RecordOnlinePaymentFees $frais,
    ) {}

    /**
     * Rattrapage quotidien (ADR 0007) : relit au PSP, page après page, les intentions vivantes depuis plus de `reconcile_after_hours` (une intention que le PSP ignore encore après `expire_unknown_after_days` expire localement : un succès tardif l'emporte toujours), puis rejoue
     * `PaymentConfirmed` pour tout paiement confirmé que Rent n'a pas encore imputé (l'imputation est idempotente sur la clé du PSP).
     *
     * Une intention que le locataire n'a jamais payée reste ouverte chez le PSP : passé `expire_unknown_after_days`, elle y est annulée
     * puis expire localement. Les frais d'un paiement réussi encore inconnus sont relus. Un paiement que le PSP refuse de relire (compte
     * déconnecté, panne) est compté en échec sans arrêter les autres.
     *
     * @return array{synced: int, replayed: int, fees: int, failed: int}
     */
    public function handle(CarbonImmutable $now): array
    {
        $synced = 0;
        $replayed = 0;
        $fees = 0;
        $failed = 0;

        $avant = $now->subHours((int) config('payments.reconcile_after_hours'));
        $abandon = $now->subDays((int) config('payments.expire_unknown_after_days'));
        $lot = max(1, (int) config('payments.reconcile_batch'));
        $dernier = null;

        do {
            $page = $this->paiements->liveBefore($avant, $dernier, $lot);

            foreach ($page as $paiement) {
                $dernier = $paiement->id;

                if ($paiement->provider !== $this->passerelle->name()) {
                    continue;
                }

                try {
                    $synced += (int) $this->sync($paiement, $abandon);
                } catch (ApiProblem) {
                    Log::error('Rapprochement d\'un paiement en ligne impossible : repris au prochain passage', ['online_payment_id' => $paiement->id]);
                    $failed++;
                }
            }
        } while (count($page) === $lot);

        foreach ($this->paiements->succeededWithoutFees($now->subDays((int) config('payments.replay_confirmed_days'))) as $paiement) {
            $fees += (int) $this->frais->handle($paiement);
        }

        foreach ($this->paiements->succeededSince($now->subDays((int) config('payments.replay_confirmed_days'))) as $paiement) {
            if (! $this->contexte->run($paiement->organization_id, fn (): bool => $this->loyers->isRecorded('psp:'.$paiement->provider.':'.$paiement->provider_reference))) {
                $this->replay($paiement, $now);
                $replayed++;
            }
        }

        return ['synced' => $synced, 'replayed' => $replayed, 'fees' => $fees, 'failed' => $failed];
    }

    private function sync(OnlinePayment $paiement, CarbonImmutable $abandon): bool
    {
        $etat = $this->passerelle->fetch((string) $paiement->provider_reference, $paiement->provider_account_id);

        if ($etat === null) {
            return $paiement->created_at < $abandon && $this->statut->handle($paiement, OnlinePaymentStatus::Expired);
        }

        if ($etat->status === OnlinePaymentStatus::Pending && $paiement->created_at < $abandon) {
            $this->passerelle->cancel((string) $paiement->provider_reference, $paiement->provider_account_id);
            $etat = $this->passerelle->fetch((string) $paiement->provider_reference, $paiement->provider_account_id);

            if ($etat === null || $etat->status === OnlinePaymentStatus::Cancelled) {
                return $this->statut->handle($paiement, OnlinePaymentStatus::Expired);
            }
        }

        return $this->statut->handle($paiement, $etat->status, null, $etat->amount, $etat->currency);
    }

    private function replay(OnlinePayment $paiement, CarbonImmutable $now): void
    {
        Log::warning('Paiement en ligne confirmé non imputé : confirmation rejouée', ['online_payment_id' => $paiement->id]);
        PaymentConfirmed::dispatch($paiement->id, $paiement->organization_id, $paiement->lease_id, $paiement->party_id, $paiement->provider, (string) $paiement->provider_reference, (int) $paiement->amount->getAmount(), $paiement->currency, $paiement->method->value, ($paiement->confirmed_at ?? $now)->toDateString());
    }
}
