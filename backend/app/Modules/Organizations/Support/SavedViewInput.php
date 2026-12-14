<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Support;

use Closure;

final class SavedViewInput
{
    private const int MAX_KEYS = 20;

    private const int MAX_ITEMS = 50;

    private const int MAX_TEXT = 200;

    private const int MAX_ITEM_TEXT = 100;

    private const int MAX_BYTES = 4096;

    /**
     * @return list<mixed>
     */
    public static function name(): array
    {
        return ['string', 'max:60', 'regex:/^[^\p{C}]+$/u'];
    }

    /**
     * La valeur reçue se lit dans la requête, pas dans le paramètre de la règle : le validateur y remplace les points des clés.
     *
     * @param  Closure(): mixed  $recue
     */
    public static function filters(Closure $recue): Closure
    {
        return function (string $attribute, mixed $value, Closure $fail) use ($recue): void {
            if (! self::accepts($recue())) {
                $fail('Les filtres de la vue ne sont pas acceptés.');
            }
        };
    }

    private static function accepts(mixed $filtres): bool
    {
        if (! is_array($filtres) || ($filtres !== [] && array_is_list($filtres)) || count($filtres) > self::MAX_KEYS) {
            return false;
        }

        foreach ($filtres as $cle => $valeur) {
            if (preg_match('/^[a-zA-Z][a-zA-Z0-9_-]{0,39}$/D', (string) $cle) !== 1 || ! self::acceptsValue($valeur)) {
                return false;
            }
        }

        $encode = json_encode($filtres);

        return $encode !== false && strlen($encode) <= self::MAX_BYTES;
    }

    private static function acceptsValue(mixed $valeur): bool
    {
        if ($valeur === null || is_bool($valeur) || is_int($valeur)) {
            return true;
        }

        if (is_string($valeur)) {
            return mb_strlen($valeur) <= self::MAX_TEXT;
        }

        return is_array($valeur)
            && array_is_list($valeur)
            && count($valeur) <= self::MAX_ITEMS
            && array_all($valeur, fn (mixed $v): bool => is_int($v) || (is_string($v) && mb_strlen($v) <= self::MAX_ITEM_TEXT));
    }
}
