<?php

declare(strict_types=1);

namespace App\Modules\Leases\PublicApi;

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Documents\PublicApi\Certificates;
use App\Modules\Leases\Queries\InsuranceSubmissions;
use Carbon\CarbonImmutable;

/**
 * Assurance habitation d'un bail pour les autres modules ; suppose un contexte d'organisation.
 */
final readonly class LeaseInsurances
{
    public function __construct(private Certificates $pieces, private InsuranceSubmissions $depots) {}

    /**
     * Dernière fin de validité connue (Y-m-d), même passée ; null sans attestation enregistrée.
     */
    public function coveredUntil(string $leaseId, CarbonImmutable $today): ?string
    {
        return $this->pieces->leaseCoverage($leaseId, CertificateTypeSemantic::HomeInsurance, $today)->endsOn?->toDateString();
    }

    /**
     * Assureur de la dernière attestation acceptée de chaque bail ; les baux sans dépôt accepté sont absents.
     *
     * @param  list<string>  $leaseIds
     * @return array<string, string> par identifiant de bail
     */
    public function insurers(array $leaseIds): array
    {
        return $this->depots->insurers($leaseIds);
    }
}
