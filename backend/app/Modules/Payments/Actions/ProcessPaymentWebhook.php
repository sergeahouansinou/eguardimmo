<?php

declare(strict_types=1);

namespace App\Modules\Payments\Actions;

use App\Modules\Payments\Enums\ErrorCode;
use App\Modules\Payments\Enums\OnlinePaymentStatus;
use App\Modules\Payments\Gateways\PaymentGateway;
use App\Modules\Payments\Models\OnlinePayment;
use App\Modules\Payments\Models\PaymentProviderEvent;
use App\Modules\Payments\Queries\OnlinePayments;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\Log;

final readonly class ProcessPaymentWebhook
{
    public function __construct(
        private PaymentGateway $passerelle,
        private OnlinePayments $paiements,
        private ApplyOnlinePaymentStatus $statut,
        private SyncPaymentAccountStatus $comptes,
        private RecordOnlinePaymentFees $frais,
    ) {}

    /**
     * Le corps n'est cru qu'après vérification de la signature sur le texte brut ; l'événement est unique sur (fournisseur, identifiant) :
     * un rejeu est acquitté sans second effet. Un événement sans paiement connu ou d'un type ignoré est acquitté aussi, pour que le PSP cesse de le renvoyer.
     */
    public function handle(string $fournisseur, string $corps, ?string $signature): void
    {
        if ($fournisseur !== $this->passerelle->name()) {
            throw ErrorCode::WebhookSignatureInvalid->problem();
        }

        $evenement = $this->passerelle->readWebhook($corps, $signature);

        try {
            $trace = PaymentProviderEvent::query()->create(['provider' => $fournisseur, 'event_id' => $evenement->eventId, 'type' => $evenement->type, 'received_at' => now()]);
        } catch (UniqueConstraintViolationException) {
            $trace = PaymentProviderEvent::query()->where('provider', $fournisseur)->where('event_id', $evenement->eventId)->firstOrFail();

            if ($trace->processed_at !== null) {
                return;
            }
        }

        if ($evenement->accountStatus !== null && $evenement->connectedAccountId !== null) {
            $this->comptes->handle($fournisseur, $evenement->connectedAccountId, $evenement->accountStatus);
        }

        if ($evenement->status !== null && $evenement->providerReference !== null) {
            $paiement = $this->paiements->byReference($fournisseur, $evenement->providerReference);

            if ($paiement !== null && $this->fromPaymentAccount($paiement, $evenement->connectedAccountId)) {
                $this->statut->handle($paiement, $evenement->status, $evenement->failureCode, $evenement->amount, $evenement->currency);

                if ($evenement->status === OnlinePaymentStatus::Succeeded) {
                    $this->frais->handle($paiement);
                }
            }
        }

        $trace->forceFill(['processed_at' => now()])->save();
    }

    /**
     * Une notification signée par la plateforme mais émise pour un autre compte connecté que celui de l'intention ne la fait jamais avancer.
     */
    private function fromPaymentAccount(OnlinePayment $paiement, ?string $compte): bool
    {
        if ($paiement->provider_account_id === null || $compte === null || hash_equals($paiement->provider_account_id, $compte)) {
            return true;
        }

        Log::critical('Notification de paiement émise par un autre compte connecté : ignorée', ['online_payment_id' => $paiement->id]);

        return false;
    }
}
