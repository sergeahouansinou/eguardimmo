<?php

declare(strict_types=1);

namespace App\Modules\Leases\Support;

use Money\Currencies\ISOCurrencies;
use Money\Money;

final class MoneyText
{
    /**
     * Montant en unités mineures présenté à la française sans passer par un flottant : « 1 234,50 € », « 450 000 XOF ».
     */
    public static function fr(Money $montant): string
    {
        $devise = $montant->getCurrency();
        $decimales = (new ISOCurrencies)->subunitFor($devise);
        $total = (int) $montant->getAmount();
        $absolu = abs($total);
        $entier = $decimales === 0 ? $absolu : intdiv($absolu, 10 ** $decimales);
        $partie = $decimales === 0 ? '' : ','.str_pad((string) ($absolu % (10 ** $decimales)), $decimales, '0', STR_PAD_LEFT);
        $symbole = match ($devise->getCode()) {
            'EUR' => '€',
            'USD' => '$',
            default => $devise->getCode(),
        };

        return ($total < 0 ? '-' : '').number_format($entier, 0, '', "\u{202F}").$partie."\u{00A0}".$symbole;
    }
}
