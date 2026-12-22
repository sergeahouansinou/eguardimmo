<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

/**
 * SIREN (9 chiffres) et SIRET (14 chiffres) : clé de Luhn de l'INSEE ; l'établissement d'un SIRET est celui de son SIREN.
 */
final class FrenchCompanyNumber
{
    private const string LA_POSTE_SIREN = '356000000';

    public static function validSiren(string $siren): bool
    {
        return preg_match('/^[0-9]{9}$/', $siren) === 1 && self::luhn($siren);
    }

    public static function validSiret(string $siret, ?string $siren = null): bool
    {
        if (preg_match('/^[0-9]{14}$/', $siret) !== 1 || ! self::validSiren(substr($siret, 0, 9))) {
            return false;
        }

        if ($siren !== null && substr($siret, 0, 9) !== $siren) {
            return false;
        }

        if (str_starts_with($siret, self::LA_POSTE_SIREN)) {
            return array_sum(array_map('intval', str_split($siret))) % 5 === 0;
        }

        return self::luhn($siret);
    }

    private static function luhn(string $chiffres): bool
    {
        $somme = 0;

        foreach (array_reverse(str_split($chiffres)) as $rang => $chiffre) {
            $valeur = (int) $chiffre;

            if ($rang % 2 === 1) {
                $valeur *= 2;
                $valeur -= $valeur > 9 ? 9 : 0;
            }

            $somme += $valeur;
        }

        return $somme % 10 === 0;
    }
}
