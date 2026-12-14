<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;

/**
 * Ce que le formulaire d'intervention annonce pour un lot avant toute saisie : mandant, plafond de travaux et locataire. Lecture seule.
 */
final readonly class InterventionContext
{
    public function __construct(
        private UnitDirectory $lots,
        private MandateDirectory $mandats,
        private LeaseDirectory $baux,
        private PartyDirectory $parties,
        private InterventionSheet $fiches,
    ) {}

    /**
     * Lève unit_not_found hors de l'organisation courante.
     *
     * @return array<string, mixed>
     */
    public function of(string $unitId, CarbonImmutable $today): array
    {
        $lot = $this->lots->find($unitId);
        $couverture = $this->mandats->coveringUnit($lot->id, $today);
        $mandant = $couverture === null ? null : ($this->parties->contactCards([$couverture->mandantPartyId])[$couverture->mandantPartyId] ?? null);
        $occupation = $this->baux->occupancyAt([$lot->id], $today)[0] ?? null;

        return [
            'unit' => ['id' => $lot->id, 'reference' => $lot->reference, 'property_name' => $lot->propertyName],
            'property' => ['id' => $lot->propertyId, 'name' => $lot->propertyName],
            'mandate' => $couverture === null ? null : ['id' => $couverture->mandateId, 'reference' => $couverture->reference, 'is_suspended' => $couverture->isSuspended],
            'mandant' => $mandant === null ? null : ['id' => $mandant->id, 'name' => $mandant->displayName],
            'works_limit' => $couverture === null ? null : ['amount' => $couverture->worksLimitAmount, 'currency' => $couverture->currency],
            'lease' => $occupation === null ? null : ['id' => $occupation->leaseId, 'reference' => $occupation->leaseReference],
            'tenants' => $occupation === null ? [] : $this->fiches->tenants($occupation->leaseId, $today),
        ];
    }
}
