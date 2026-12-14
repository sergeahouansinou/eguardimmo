<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Documents\Enums\SubjectType;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Modules\Reporting\Data\LeaseDetailData;
use Carbon\CarbonImmutable;
use Money\Currency;

final readonly class LeaseDetail
{
    public function __construct(
        private LeaseDirectory $baux,
        private LeaseBook $carnet,
        private PartyLinks $comptes,
        private LedgerReader $grandLivre,
        private TenancyFacts $faits,
    ) {}

    /**
     * Lève lease_not_found hors de l'organisation courante.
     */
    public function of(string $leaseId, CarbonImmutable $today): LeaseDetailData
    {
        $bail = $this->baux->find($leaseId);
        $carte = $this->carnet->of($today, [$bail->id])[$bail->id];
        $devise = $bail->currency === '' ? null : new Currency($bail->currency);

        return new LeaseDetailData(
            lease: $carte,
            linkedPartyIds: array_keys($this->comptes->accountsOf(array_keys($carte->tenants))),
            depositHeld: $devise === null ? null : $this->grandLivre->depositBalance($bail->id, $devise, $today),
            installments: $this->faits->installments($bail->id),
            counts: [
                'documents' => $this->faits->documents([[SubjectType::Lease->value, [$bail->id]]]),
                'inspections' => $this->faits->inspections($bail->id),
            ],
        );
    }
}
