<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Support;

use App\Shared\Csv\CsvField;
use Carbon\CarbonImmutable;
use Money\Money;

final class Csv
{
    /**
     * UTF-8 avec BOM, séparateur `;`, fins de ligne CRLF. Un montant sort brut (un solde négatif reste un nombre pour le tableur),
     * une date en ISO ; toute autre cellule passe par `CsvField` (anti-formule).
     *
     * @param  list<list<string|int|Money|CarbonImmutable|null>>  $lignes
     */
    public static function render(array $lignes): string
    {
        return "\u{FEFF}".implode("\r\n", array_map(fn (array $ligne): string => implode(';', array_map(self::cell(...), $ligne)), $lignes))."\r\n";
    }

    private static function cell(string|int|Money|CarbonImmutable|null $valeur): string
    {
        return match (true) {
            $valeur instanceof Money => AmountText::plain($valeur),
            $valeur instanceof CarbonImmutable => CsvField::render($valeur->format('Y-m-d')),
            default => CsvField::render($valeur),
        };
    }
}
