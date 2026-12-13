<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Actions;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Models\BillingProviderEvent;
use Illuminate\Database\UniqueConstraintViolationException;

final readonly class ProcessBillingWebhook
{
    public function __construct(private BillingGateway $passerelle, private SyncBillingState $synchroniser) {}

    /**
     * L'événement ne sert qu'à savoir quel abonnement relire : l'état appliqué est toujours celui que rend le prestataire à cet instant,
     * ce qui rend l'ordre d'arrivée et les rejeux sans effet.
     */
    public function handle(string $fournisseur, string $corps, ?string $signature): void
    {
        if ($fournisseur !== $this->passerelle->name()) {
            throw ErrorCode::BillingWebhookSignatureInvalid->problem();
        }

        $evenement = $this->passerelle->readWebhook($corps, $signature);

        try {
            $trace = BillingProviderEvent::query()->create(['provider' => $fournisseur, 'event_id' => $evenement->eventId, 'type' => $evenement->type, 'received_at' => now()]);
        } catch (UniqueConstraintViolationException) {
            $trace = BillingProviderEvent::query()->where('provider', $fournisseur)->where('event_id', $evenement->eventId)->firstOrFail();

            if ($trace->processed_at !== null) {
                return;
            }
        }

        if ($evenement->subscriptionId !== null) {
            $this->synchroniser->handle($fournisseur, $this->passerelle->subscription($evenement->subscriptionId), $evenement->checkoutOrganizationId);
        }

        $trace->forceFill(['processed_at' => now()])->save();
    }
}
