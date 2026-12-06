<?php

declare(strict_types=1);

namespace App\Shared\Countries;

use LogicException;

/**
 * Pays acceptés par l'application. Les règles légales (bail, quittance, fiscalité) restent par module :
 * un pays listé ici sans règles lève l'erreur de juridiction du module, sans repli.
 */
final class CountryRegistry
{
    /**
     * @var array<string, array{string, string, non-empty-string, string, string, 5?: bool}>
     */
    private const array COUNTRIES = [
        'BE' => ['Belgique', 'Belgium', 'EUR', 'Europe/Brussels', '32', true],
        'BF' => ['Burkina Faso', 'Burkina Faso', 'XOF', 'Africa/Ouagadougou', '226'],
        'BI' => ['Burundi', 'Burundi', 'BIF', 'Africa/Bujumbura', '257'],
        'BJ' => ['Bénin', 'Benin', 'XOF', 'Africa/Porto-Novo', '229'],
        'CA' => ['Canada', 'Canada', 'CAD', 'America/Toronto', '1'],
        'CD' => ['Congo - Kinshasa', 'Congo - Kinshasa', 'CDF', 'Africa/Kinshasa', '243', true],
        'CF' => ['Centrafrique', 'Central African Republic', 'XAF', 'Africa/Bangui', '236'],
        'CG' => ['Congo - Brazzaville', 'Congo - Brazzaville', 'XAF', 'Africa/Brazzaville', '242'],
        'CH' => ['Suisse', 'Switzerland', 'CHF', 'Europe/Zurich', '41', true],
        'CI' => ['Côte d\'Ivoire', 'Côte d\'Ivoire', 'XOF', 'Africa/Abidjan', '225'],
        'CM' => ['Cameroun', 'Cameroon', 'XAF', 'Africa/Douala', '237'],
        'DJ' => ['Djibouti', 'Djibouti', 'DJF', 'Africa/Djibouti', '253'],
        'DZ' => ['Algérie', 'Algeria', 'DZD', 'Africa/Algiers', '213', true],
        'FR' => ['France', 'France', 'EUR', 'Europe/Paris', '33', true],
        'GA' => ['Gabon', 'Gabon', 'XAF', 'Africa/Libreville', '241'],
        'GN' => ['Guinée', 'Guinea', 'GNF', 'Africa/Conakry', '224'],
        'HT' => ['Haïti', 'Haiti', 'HTG', 'America/Port-au-Prince', '509'],
        'KM' => ['Comores', 'Comoros', 'KMF', 'Indian/Comoro', '269'],
        'LU' => ['Luxembourg', 'Luxembourg', 'EUR', 'Europe/Luxembourg', '352'],
        'MC' => ['Monaco', 'Monaco', 'EUR', 'Europe/Monaco', '377'],
        'MG' => ['Madagascar', 'Madagascar', 'MGA', 'Indian/Antananarivo', '261', true],
        'ML' => ['Mali', 'Mali', 'XOF', 'Africa/Bamako', '223'],
        'NE' => ['Niger', 'Niger', 'XOF', 'Africa/Niamey', '227'],
        'RW' => ['Rwanda', 'Rwanda', 'RWF', 'Africa/Kigali', '250', true],
        'SC' => ['Seychelles', 'Seychelles', 'SCR', 'Indian/Mahe', '248'],
        'SN' => ['Sénégal', 'Senegal', 'XOF', 'Africa/Dakar', '221'],
        'ST' => ['Sao Tomé-et-Principe', 'Sao Tome and Principe', 'STN', 'Africa/Sao_Tome', '239'],
        'TD' => ['Tchad', 'Chad', 'XAF', 'Africa/Ndjamena', '235'],
        'TG' => ['Togo', 'Togo', 'XOF', 'Africa/Lome', '228'],
        'TN' => ['Tunisie', 'Tunisia', 'TND', 'Africa/Tunis', '216'],
        'VU' => ['Vanuatu', 'Vanuatu', 'VUV', 'Pacific/Efate', '678'],
    ];

    /**
     * Pays sans code postal d'usage courant : l'adresse s'y saisit sans lui.
     */
    private const array POSTAL_CODE_OPTIONAL = ['BF', 'BI', 'BJ', 'CD', 'CF', 'CG', 'CI', 'CM', 'DJ', 'GA', 'GN', 'KM', 'ML', 'NE', 'RW', 'SC', 'ST', 'TD', 'TG', 'VU'];

    public static function requiresPostalCode(string $code): bool
    {
        return ! in_array($code, self::POSTAL_CODE_OPTIONAL, true);
    }

    /**
     * @return list<string>
     */
    public static function codes(): array
    {
        return array_keys(self::COUNTRIES);
    }

    /**
     * @return list<Country>
     */
    public static function all(): array
    {
        return array_map(self::get(...), self::codes());
    }

    public static function find(string $code): ?Country
    {
        $ligne = self::COUNTRIES[$code] ?? null;

        return $ligne === null ? null : new Country($code, $ligne[0], $ligne[1], $ligne[2], $ligne[3], $ligne[4], $ligne[5] ?? false);
    }

    public static function get(string $code): Country
    {
        return self::find($code) ?? throw new LogicException("Pays inconnu : {$code}.");
    }
}
