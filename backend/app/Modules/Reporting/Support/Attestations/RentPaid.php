<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support\Attestations;

use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Rent\PublicApi\PaymentDirectory;
use App\Modules\Reporting\Data\RentPaidData;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Loyers réellement encaissés d'un bail : imputations des encaissements non annulés reçus sur la période, au grand livre de Rent.
 */
final readonly class RentPaid
{
    public function __construct(private PaymentDirectory $encaissements) {}

    public function of(string $leaseId, CarbonImmutable $from, CarbonImmutable $to, string $currency): RentPaidData
    {
        if ($currency === '') {
            throw new \InvalidArgumentException('Le bail n\'a pas de devise : attestation impossible.');
        }

        $lignes = [];
        $loyer = 0;
        $charges = 0;
        $total = 0;

        foreach ($this->encaissements->receivedBetween($from, $to, new Currency($currency)) as $paiement) {
            if ($paiement->leaseId !== $leaseId || $paiement->status === PaymentStatus::Cancelled) {
                continue;
            }

            foreach ($paiement->allocations as $imputation) {
                $part = (int) $imputation->rent->getAmount();
                $frais = (int) $imputation->charges->getAmount();
                $montant = (int) $imputation->amount->getAmount();
                $lignes[] = [
                    'received_on' => $paiement->receivedOn,
                    'method' => $paiement->method->value,
                    'period_start' => $imputation->periodStart,
                    'period_end' => $imputation->periodEnd,
                    'rent' => $part,
                    'charges' => $frais,
                    'total' => $montant,
                ];
                $loyer += $part;
                $charges += $frais;
                $total += $montant;
            }
        }

        usort($lignes, fn (array $a, array $b): int => [$a['period_start'], $a['received_on']] <=> [$b['period_start'], $b['received_on']]);

        return new RentPaidData($loyer, $charges, $total, $lignes);
    }
}
