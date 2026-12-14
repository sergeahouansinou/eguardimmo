<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Collections;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\OwnerFunds\PublicApi\PaymentFeeEstimator;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\Data\OpenInstallmentData;
use App\Modules\Rent\PublicApi\PaymentDirectory;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Ce que ferait la saisie d'un paiement : imputation du plus ancien au plus récent, reste dû, part estimée du mandant. N'écrit rien.
 */
final readonly class CollectionPreview
{
    public function __construct(
        private PaymentDirectory $encaissements,
        private LeaseDirectory $baux,
        private LeaseParticipants $participants,
        private UnitDirectory $lots,
        private PartyDirectory $parties,
        private MandateDirectory $mandats,
        private OwnerFeeDirectory $honoraires,
        private PaymentFeeEstimator $estimation,
        private OrganizationDirectory $organisation,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(string $leaseId, ?int $amount, CarbonImmutable $receivedOn): array
    {
        $bail = $this->baux->find($leaseId);
        $ouvertes = $this->encaissements->openInstallments($bail->id);
        $devise = isset($ouvertes[0]) ? $ouvertes[0]->outstanding->getCurrency() : $this->organisation->currency();
        $du = array_sum(array_map(fn (OpenInstallmentData $e): int => (int) $e->outstanding->getAmount(), $ouvertes));
        $defaut = isset($ouvertes[0]) ? (int) $ouvertes[0]->outstanding->getAmount() : null;
        $montant = $amount ?? $defaut ?? 0;
        $lotId = ($bail->units[0] ?? null)?->unitId;
        $lot = $lotId === null ? null : ($this->lots->findMany([$lotId])[$lotId] ?? null);
        $couverture = $lotId === null ? null : $this->mandats->coveringUnit($lotId, $receivedOn);
        $locataireId = ($this->participants->tenantsAt($bail->id, $receivedOn)[0] ?? null)?->partyId;
        $personnes = $this->parties->findMany(array_values(array_filter([$locataireId, $couverture?->mandantPartyId])));
        $personne = fn (?string $id): ?array => $id === null || ! isset($personnes[$id]) ? null : ['id' => $id, 'name' => $personnes[$id]->displayName];
        $reste = $montant;
        $imputations = [];
        $parts = [];

        foreach ($ouvertes as $i => $echeance) {
            if ($reste <= 0) {
                break;
            }

            $part = min($reste, (int) $echeance->outstanding->getAmount());
            $reste -= $part;
            $imputations[] = ['installment_id' => $echeance->installmentId, 'amount' => Amount::minor($part, $devise)];

            if ($couverture !== null) {
                $parts['echeance-'.$i] = [
                    'mandate_id' => $couverture->mandateId,
                    'date' => $receivedOn->toDateString(),
                    'rent' => $this->share($part, $echeance->rent, $echeance->total),
                    'charges' => $this->share($part, $echeance->charges, $echeance->total),
                ];
            }
        }

        $estimes = $parts !== [] && $this->honoraires->isActive()
            ? $this->estimation->estimate($parts, $this->honoraires->vatRatePcm($receivedOn), $devise)
            : [];
        $frais = $estimes === [] || in_array(null, $estimes, true) ? null : (int) array_sum($estimes);

        return [
            'lease' => ['id' => $bail->id, 'reference' => $bail->reference],
            'tenant' => $personne($locataireId),
            'unit' => $lot === null ? null : ['id' => $lot->id, 'reference' => $lot->reference, 'property_id' => $lot->propertyId, 'property_name' => $lot->propertyName],
            'mandant' => $personne($couverture?->mandantPartyId),
            'open_installments' => array_map(fn (OpenInstallmentData $e): array => [
                'id' => $e->installmentId,
                'due_date' => $e->dueDate,
                'period' => ['start' => $e->periodStart, 'end' => $e->periodEnd],
                'outstanding' => Amount::of($e->outstanding),
            ], $ouvertes),
            'due_total' => Amount::minor((int) $du, $devise),
            'default_amount' => $defaut === null ? null : Amount::minor($defaut, $devise),
            'amount' => Amount::minor($montant, $devise),
            'allocations' => $imputations,
            'advance' => Amount::minor(max(0, $reste), $devise),
            'remaining_due' => Amount::minor((int) max(0, $du - $montant), $devise),
            'fees' => $frais === null ? null : ['amount' => Amount::minor($frais, $devise), 'estimated' => true],
            'owner_share' => $frais === null ? null : Amount::minor($montant - max(0, $reste) - $frais, $devise),
        ];
    }

    private function share(int $part, Money $composante, Money $total): int
    {
        return $total->isPositive()
            ? (int) (new Money($part, $total->getCurrency()))->multiply($composante->getAmount())->divide($total->getAmount())->getAmount()
            : 0;
    }
}
