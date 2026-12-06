<?php

declare(strict_types=1);

namespace App\Modules\Leases\PublicApi;

use App\Modules\Leases\Data\ConvertedAmountData;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

/**
 * Montants de l'ancienne application (ADR 0009) : décimales de la base source vers unités mineures, sans calcul flottant.
 */
final class LegacyAmounts
{
    /**
     * Null si la valeur n'est pas un nombre décimal.
     *
     * @param  non-empty-string  $currency
     */
    public static function convert(mixed $value, string $currency): ?ConvertedAmountData
    {
        // SQLite rend un décimal en flottant : il est relu comme texte à deux décimales, l'échelle de l'ancienne base.
        $texte = match (true) {
            is_float($value) => number_format($value, 2, '.', ''),
            is_int($value) => (string) $value,
            is_string($value) => trim($value),
            default => '',
        };

        if (preg_match('/^(-?)(\d{1,15})(?:\.(\d+))?$/D', $texte, $morceaux) !== 1) {
            return null;
        }

        $echelle = (new ISOCurrencies)->subunitFor(new Currency($currency));
        $fraction = $morceaux[3] ?? '';
        $minor = (int) ($morceaux[2].str_pad(substr($fraction, 0, $echelle), $echelle, '0'));
        $reste = substr($fraction, $echelle);

        if ($reste !== '' && $reste[0] >= '5') {
            $minor++;
        }

        return new ConvertedAmountData($morceaux[1] === '-' ? -$minor : $minor, trim($reste, '0') !== '');
    }
}
