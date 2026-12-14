<?php

declare(strict_types=1);

namespace App\Shared\Money;

use Money\Currencies\ISOCurrencies;
use Money\Currency;

/** Montant saisi dans une recherche (« 1 220,00 € », « -12.5 ») en unités mineures, sans signe ; null si ce n'en est pas un. */
final class SearchAmount
{
    /**
     * @param  non-empty-string  $currency
     */
    public static function minor(string $term, string $currency): ?int
    {
        $texte = (string) preg_replace('/[\s\x{00A0}\x{202F}€]|^[+\-−]/u', '', trim($term));
        $decimales = (new ISOCurrencies)->subunitFor(new Currency($currency));

        if (preg_match('/^(\d{1,12})(?:[.,](\d*))?$/D', $texte, $m) !== 1 || strlen($m[2] ?? '') > $decimales) {
            return null;
        }

        return (int) ($m[1].str_pad($m[2] ?? '', $decimales, '0'));
    }
}
