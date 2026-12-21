<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use Money\Currencies\ISOCurrencies;
use Money\Money;

/**
 * Montant en texte décimal à virgule d'après les unités minorées entières : aucune division flottante.
 */
final class AmountText
{
    private const string ESPACE_FINE = "\u{202F}";

    public static function plain(Money $montant): string
    {
        [$negatif, $entier, $decimales] = self::decouper($montant);

        return ($negatif ? '-' : '').$entier.($decimales === '' ? '' : ','.$decimales);
    }

    public static function grouped(Money $montant): string
    {
        [$negatif, $entier, $decimales] = self::decouper($montant);
        $groupe = implode(self::ESPACE_FINE, array_reverse(array_map(strrev(...), str_split(strrev($entier), 3))));

        return ($negatif ? '-' : '').$groupe.($decimales === '' ? '' : ','.$decimales);
    }

    /**
     * @return array{bool, string, string}
     */
    private static function decouper(Money $montant): array
    {
        $decimales = (new ISOCurrencies)->subunitFor($montant->getCurrency());
        $brut = $montant->getAmount();
        $negatif = str_starts_with($brut, '-');
        $chiffres = str_pad(ltrim($brut, '-'), $decimales + 1, '0', STR_PAD_LEFT);

        return [
            $negatif,
            $decimales === 0 ? $chiffres : substr($chiffres, 0, -$decimales),
            $decimales === 0 ? '' : substr($chiffres, -$decimales),
        ];
    }
}
