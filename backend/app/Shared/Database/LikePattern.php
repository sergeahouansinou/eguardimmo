<?php

declare(strict_types=1);

namespace App\Shared\Database;

/** Motif « contient » à utiliser avec `ESCAPE '!'`. */
final class LikePattern
{
    public static function contains(string $term): string
    {
        return '%'.str_replace(['!', '%', '_'], ['!!', '!%', '!_'], mb_strtolower($term)).'%';
    }
}
