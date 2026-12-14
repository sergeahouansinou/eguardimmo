<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use Money\Currency;
use Money\Money;

final class Amount
{
    /**
     * @return array{amount: int, currency: string}
     */
    public static function of(Money $montant): array
    {
        return ['amount' => (int) $montant->getAmount(), 'currency' => $montant->getCurrency()->getCode()];
    }

    /**
     * @return array{amount: int, currency: string}
     */
    public static function minor(int $montant, Currency $devise): array
    {
        return ['amount' => $montant, 'currency' => $devise->getCode()];
    }

    /**
     * Somme des montants de la devise donnée ; une autre devise est ignorée.
     *
     * @param  iterable<Money|null>  $montants
     */
    public static function sum(iterable $montants, Currency $devise): Money
    {
        $total = new Money(0, $devise);

        foreach ($montants as $montant) {
            if ($montant !== null && $montant->getCurrency()->equals($devise)) {
                $total = $total->add($montant);
            }
        }

        return $total;
    }
}
