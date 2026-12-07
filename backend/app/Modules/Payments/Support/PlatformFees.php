<?php

declare(strict_types=1);

namespace App\Modules\Payments\Support;

use App\Modules\Payments\Models\PaymentFeeSchedule;
use Carbon\CarbonImmutable;
use Money\Money;

/**
 * Commission de la plateforme sur un paiement (ADR 0043) : ligne du barème en vigueur pour le pays du siège, dans la devise du paiement.
 * Sans ligne pour ce pays et cette devise, aucune commission. Une commission qui atteindrait le montant payé n'est pas prélevée.
 */
final class PlatformFees
{
    /**
     * @return array{schedule: PaymentFeeSchedule, amount: int}|null
     */
    public function for(string $country, Money $payment, CarbonImmutable $at): ?array
    {
        $ligne = PaymentFeeSchedule::query()
            ->where('country', strtoupper($country))
            ->where('effective_from', '<=', $at)
            ->orderByDesc('effective_from')
            ->first();

        if ($ligne === null || $ligne->currency !== $payment->getCurrency()->getCode()) {
            return null;
        }

        $commission = $ligne->amountInclTax();

        return ['schedule' => $ligne, 'amount' => $commission < (int) $payment->getAmount() ? $commission : 0];
    }
}
