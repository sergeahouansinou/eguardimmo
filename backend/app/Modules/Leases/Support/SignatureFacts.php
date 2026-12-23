<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use App\Modules\Leases\Http\Support\ApiShapes;
use App\Modules\Leases\Jurisdictions\LeaseRegimes;
use App\Modules\Leases\Models\LeaseParty;
use App\Modules\Leases\Models\LeaseTerm;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;

/**
 * Faits du bail présentés au signataire : recalculés par le serveur à chaque lecture, jamais repris du client.
 * Suppose un contexte d'organisation. Ni note interne, ni champs personnalisés, ni coordonnées d'autres parties.
 */
final readonly class SignatureFacts
{
    public function __construct(
        private OrganizationDirectory $organisations,
        private LeaseRegimes $regimes,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(LeaseView $vue, string $partyId): array
    {
        $bail = $vue->lease;
        $principal = $vue->mainUnit();
        $lot = $principal === null ? null : ($vue->unitData[$principal->unit_id] ?? null);
        $adresse = $lot === null ? null : implode(', ', array_filter([$lot->address['line1'], $lot->address['line2'] ?? null, trim($lot->address['postal_code'].' '.$lot->address['city'])]));
        $regime = $this->regimes->supports($bail->jurisdiction, $bail->regime_key) ? $this->regimes->for($bail->jurisdiction, $bail->regime_key)->label() : $bail->regime_key;
        $locataire = array_values(array_filter($vue->parties, fn (LeaseParty $ligne): bool => $ligne->party_id === $partyId))[0] ?? null;

        return [
            'reference' => $bail->reference,
            'title' => $regime,
            'unit_reference' => $lot?->reference,
            'address' => $adresse,
            'landlord_name' => $this->organisations->names([$bail->organization_id])[$bail->organization_id] ?? '',
            'tenant_name' => $locataire === null || ! isset($vue->partyData[$locataire->party_id]) ? '' : $vue->partyData[$locataire->party_id]->displayName,
            'starts_on' => $bail->starts_on->toDateString(),
            'duration_months' => $bail->duration_months,
            'tacit_renewal' => $bail->tacit_renewal,
            'rent' => $this->amount($vue, 'rent'),
            'deposit' => $this->amount($vue, 'deposit'),
        ];
    }

    /**
     * @return array{amount: int, currency: string}|null
     */
    private function amount(LeaseView $vue, string $semantique): ?array
    {
        foreach ($vue->terms as $terme) {
            /** @var LeaseTerm $terme */
            if (($vue->components[$terme->component_term_id] ?? null)?->semanticKey === $semantique) {
                return ApiShapes::money($terme->amount);
            }
        }

        return null;
    }
}
