<?php

declare(strict_types=1);

namespace App\Shared\Http;

use Illuminate\Support\Str;

/**
 * Recherche, tri, pagination et options des listes composées en PHP.
 */
final class ListWindow
{
    public static function plain(string $texte): string
    {
        return mb_strtolower(Str::ascii($texte));
    }

    /**
     * @param  list<string|null>  $textes
     */
    public static function found(array $textes, ?string $terme): bool
    {
        if ($terme === null) {
            return true;
        }

        $aiguille = self::plain($terme);

        foreach ($textes as $texte) {
            if ($texte !== null && str_contains(self::plain($texte), $aiguille)) {
                return true;
            }
        }

        return false;
    }

    /**
     * @template T
     *
     * @param  list<T>  $lignes
     * @return array{rows: list<T>, meta: array{page: int, per_page: int, total: int, last_page: int, as_of: string}}
     */
    public static function page(array $lignes, int $page, int $parPage, string $jour): array
    {
        $total = count($lignes);

        return [
            'rows' => array_slice($lignes, ($page - 1) * $parPage, $parPage),
            'meta' => ['page' => $page, 'per_page' => $parPage, 'total' => $total, 'last_page' => max(1, intdiv($total + $parPage - 1, $parPage)), 'as_of' => $jour],
        ];
    }

    /**
     * Les valeurs absentes restent en fin de liste dans les deux sens.
     */
    public static function compare(int|string|null $a, int|string|null $b, bool $descendant): int
    {
        if (($a === null) !== ($b === null)) {
            return $a === null ? 1 : -1;
        }

        $ordre = is_string($a) && is_string($b) ? strnatcmp(self::plain($a), self::plain($b)) : $a <=> $b;

        return $descendant ? -$ordre : $ordre;
    }

    /**
     * @param  array<string, string>  $libelles  par identifiant
     * @return list<array{id: string, label: string}>
     */
    public static function options(array $libelles): array
    {
        natcasesort($libelles);

        return array_map(fn (string $id, string $libelle): array => ['id' => $id, 'label' => $libelle], array_keys($libelles), array_values($libelles));
    }
}
