<?php

declare(strict_types=1);

namespace App\Modules\Payments\Actions;

use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Gateways\PaymentGateway;
use App\Modules\Payments\Models\OnlinePayment;
use App\Shared\Http\ApiProblem;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Money\Money;

final readonly class RecordOnlinePaymentFees
{
    public function __construct(
        private PaymentGateway $passerelle,
        private CurrentOrganization $contexte,
    ) {}

    /**
     * Frais réellement retenus par le PSP (ses frais, la commission de la plateforme, le net versé), une seule fois par paiement réussi.
     * Tant que le PSP ne les a pas arrêtés, ou s'il ne répond pas, le paiement reste « frais en attente » et le rapprochement les reprend :
     * jamais d'estimation. Des frais dont la somme ne redonne pas le montant payé ne sont pas crus. Vrai si les frais sont enregistrés.
     */
    public function handle(OnlinePayment $paiement): bool
    {
        if ($paiement->provider !== $this->passerelle->name() || $paiement->provider_reference === null) {
            return false;
        }

        return $this->contexte->run($paiement->organization_id, function () use ($paiement): bool {
            $courant = OnlinePayment::query()->findOrFail($paiement->id);

            if ($courant->status !== OnlinePaymentStatus::Succeeded || $courant->fees_recorded_at !== null) {
                return false;
            }

            try {
                $frais = $this->passerelle->fees((string) $courant->provider_reference, $courant->provider_account_id);
            } catch (ApiProblem) {
                Log::warning('Frais du paiement en ligne non lus : repris au rapprochement', ['online_payment_id' => $courant->id]);

                return false;
            }

            if ($frais === null) {
                return false;
            }

            if ($frais->providerFee + $frais->applicationFee + $frais->netAmount !== (int) $courant->amount->getAmount()) {
                Log::critical('Frais du PSP incohérents avec le montant payé : non enregistrés', ['online_payment_id' => $courant->id]);

                return false;
            }

            return DB::transaction(function () use ($courant, $frais): bool {
                $verrouille = OnlinePayment::query()->whereKey($courant->id)->lockForUpdate()->firstOrFail();

                if ($verrouille->fees_recorded_at !== null) {
                    return false;
                }

                $devise = $verrouille->amount->getCurrency();
                $verrouille->forceFill([
                    'provider_fee' => new Money($frais->providerFee, $devise),
                    'application_fee' => new Money($frais->applicationFee, $devise),
                    'net_amount' => new Money($frais->netAmount, $devise),
                    'fees_recorded_at' => now(),
                ])->save();

                return true;
            });
        });
    }
}
