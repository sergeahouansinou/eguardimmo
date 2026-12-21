<?php

declare(strict_types=1);

namespace App\Modules\Listings\Support;

use Illuminate\Support\Str;

/**
 * Forme de comparaison d'un texte de recherche : minuscules, sans accents, espaces réduits. Le même calcul sert à l'écriture
 * du titre et à la lecture de la requête, donc la comparaison ne dépend pas de la collation de la base.
 */
final class SearchText
{
    public const string ESCAPE = '!';

    public const int COLUMN_LENGTH = 255;

    public static function normalize(string $texte): string
    {
        return trim((string) preg_replace('/\s+/u', ' ', Str::ascii(mb_strtolower($texte))));
    }

    /**
     * Valeur stockée : la translittération peut allonger un titre (« ﬃ » donne « ffi »), la colonne ne doit jamais être dépassée.
     */
    public static function forColumn(string $texte): string
    {
        return rtrim(mb_substr(self::normalize($texte), 0, self::COLUMN_LENGTH));
    }

    /**
     * Motif LIKE « contient » : `%`, `_` et le caractère d'échappement saisis par le visiteur restent littéraux.
     */
    public static function contains(string $texte): string
    {
        return '%'.str_replace([self::ESCAPE, '%', '_'], [self::ESCAPE.self::ESCAPE, self::ESCAPE.'%', self::ESCAPE.'_'], self::normalize($texte)).'%';
    }
}
