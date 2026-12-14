<?php

declare(strict_types=1);

namespace App\Modules\Rent\PublicApi;

use App\Modules\Rent\Data\InstallmentNoticeData;
use App\Modules\Rent\Data\LeaseRentBalanceData;
use App\Modules\Rent\Data\PayableInstallmentData;
use App\Modules\Rent\Data\PayerStandingData;
use App\Modules\Rent\Data\UnpaidInstallmentData;
use App\Modules\Rent\Queries\InstallmentNotices;
use App\Modules\Rent\Queries\LeaseBalances;
use App\Modules\Rent\Queries\PayableInstallments;
use App\Modules\Rent\Queries\PayerStandings;
use App\Modules\Rent\Queries\UnpaidInstallments;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Lecture des loyers pour Recovery et Reporting ; suppose un contexte d'organisation. Les montants viennent du grand livre.
 */
final readonly class RentLedger
{
    public function __construct(
        private LeaseBalances $soldes,
        private UnpaidInstallments $impayes,
        private InstallmentNotices $avis,
        private PayableInstallments $payables,
        private PayerStandings $positions,
    ) {}

    /**
     * Lève lease_not_found hors de l'organisation courante.
     */
    public function leaseBalance(string $leaseId, ?CarbonImmutable $asOf = null): LeaseRentBalanceData
    {
        return $this->soldes->of($leaseId, $asOf ?? CarbonImmutable::today());
    }

    /**
     * Échéances appelées, non soldées et échues avant $asOf, par identifiant croissant : repartir de l'identifiant de la
     * dernière reçue. $limit est plafonné à 500.
     *
     * @return list<UnpaidInstallmentData>
     */
    public function unpaidInstallments(?CarbonImmutable $asOf = null, ?string $leaseId = null, ?string $afterId = null, int $limit = 100): array
    {
        return $this->impayes->overdue($asOf ?? CarbonImmutable::today(), $leaseId, $afterId, $limit);
    }

    /**
     * Balance à une date passée : échéances appelées au plus tard à $asOf, échues ou non, reste dû lu à cette date (zéro
     * compris), par identifiant croissant. $limit est plafonné à 500.
     *
     * @return list<UnpaidInstallmentData>
     */
    public function calledAsOf(CarbonImmutable $asOf, ?string $afterId = null, int $limit = 100): array
    {
        return $this->impayes->calledAsOf($asOf, $afterId, $limit);
    }

    /**
     * Position de paiement de ces baux : dernier encaissement, prochaine échéance, ponctualité et dernier loyer appelé.
     *
     * @param  list<string>  $leaseIds
     * @return array<string, PayerStandingData> par bail
     */
    public function payerStandings(array $leaseIds, CarbonImmutable $today, ?CarbonImmutable $since = null): array
    {
        return $this->positions->of($leaseIds, $today, $since);
    }

    /**
     * Part loyer et part charges de ces échéances ; une échéance inconnue est absente.
     *
     * @param  list<string>  $installmentIds
     * @return array<string, array{rent: Money, charges: Money}>
     */
    public function componentsOf(array $installmentIds): array
    {
        return $this->positions->components($installmentIds);
    }

    /**
     * Avis d'échéance émis de ces échéances (fichier stocké, numéro, empreinte) ; une échéance sans avis est absente.
     *
     * @param  list<string>  $installmentIds
     * @return array<string, InstallmentNoticeData> par échéance
     */
    public function noticesOf(array $installmentIds): array
    {
        return $this->avis->of($installmentIds);
    }

    /**
     * Échéances appelées d'un bail avec un reste dû strictement positif, lues au grand livre, par date d'échéance croissante.
     *
     * @return list<PayableInstallmentData>
     */
    public function payableInstallments(string $leaseId): array
    {
        return $this->payables->of($leaseId);
    }

    /**
     * Vrai si un encaissement porte déjà cette clé d'idempotence (`psp:{fournisseur}:{référence}` pour un paiement en ligne).
     */
    public function isRecorded(string $idempotencyKey): bool
    {
        return $this->payables->recorded($idempotencyKey);
    }
}
