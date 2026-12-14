<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Documents\Enums\SubjectType;
use App\Modules\Leases\PublicApi\LeaseParticipants;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\TenantDetailData;
use Carbon\CarbonImmutable;

final readonly class TenantDetail
{
    public function __construct(
        private PartyDirectory $parties,
        private PartyLinks $comptes,
        private LeaseParticipants $participants,
        private LeaseBook $carnet,
        private TenantRows $lignes,
        private TenancyFacts $faits,
    ) {}

    /**
     * Lève party_not_found hors de l'organisation courante.
     */
    public function of(string $partyId, CarbonImmutable $today): TenantDetailData
    {
        $partyId = $this->parties->find($partyId)->id;

        $ids = array_values(array_unique(array_map(fn ($l): string => $l->leaseId, $this->participants->tenanciesOf($partyId))));
        $baux = $ids === [] ? [] : $this->carnet->of($today, $ids);
        $ligne = $this->lignes->of($baux, $today, [$partyId], $partyId)[0];
        $principal = $ligne->lease;

        $autres = array_values(array_filter($baux, fn (LeaseCardData $b): bool => $b->lease->id !== $principal?->lease->id));
        usort($autres, fn (LeaseCardData $a, LeaseCardData $b): int => $b->lease->startsOn <=> $a->lease->startsOn);

        $aLHeure = 0;
        $echues = 0;

        foreach ($baux as $bail) {
            $aLHeure += $bail->standing === null ? 0 : $bail->standing->paidOnTime;
            $echues += $bail->standing === null ? 0 : $bail->standing->fallenDue;
        }

        return new TenantDetailData(
            row: $ligne,
            portalActive: $this->comptes->accountsOf([$partyId]) !== [],
            ibanLast4: $this->parties->payoutAccount($partyId, $today)?->last4,
            paidOnTime: $aLHeure,
            fallenDue: $echues,
            leases: $principal === null ? $autres : [$principal, ...$autres],
            installments: $principal === null ? null : $this->faits->installments($principal->lease->id),
            counts: [
                'leases' => count($baux),
                'documents' => $this->faits->documents([[SubjectType::Party->value, [$partyId]], [SubjectType::Lease->value, $ids]]),
                'messages' => $this->faits->conversations($partyId),
            ],
        );
    }
}
