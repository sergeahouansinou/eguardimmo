<?php

declare(strict_types=1);

namespace App\Modules\Rent\PublicApi;

use App\Modules\Rent\Data\CalledMonthData;
use App\Modules\Rent\Data\OpenInstallmentData;
use App\Modules\Rent\Data\ReceivedPaymentData;
use App\Modules\Rent\Queries\ReceivedPayments;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Lecture des encaissements et des échéances ouvertes pour les écrans composés ; suppose un contexte d'organisation. N'écrit rien.
 */
final readonly class PaymentDirectory
{
    public function __construct(private ReceivedPayments $encaissements) {}

    /**
     * @return list<ReceivedPaymentData> par date de réception croissante, annulés compris, crédits de régularisation exclus
     */
    public function receivedBetween(CarbonImmutable $from, CarbonImmutable $to, Currency $currency): array
    {
        return $this->encaissements->between($from, $to, $currency);
    }

    public function calledForMonth(CarbonImmutable $month, Currency $currency): CalledMonthData
    {
        return $this->encaissements->calledForMonth($month, $currency);
    }

    /**
     * @return list<OpenInstallmentData> dans l'ordre d'imputation de la saisie
     */
    public function openInstallments(string $leaseId): array
    {
        return $this->encaissements->openOf($leaseId);
    }
}
