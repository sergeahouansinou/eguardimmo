<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use App\Shared\Database\LikePattern;
use Illuminate\Database\Query\Builder;

/**
 * Recherche « contient » des registres paginés en base.
 */
final class SqlSearch
{
    /**
     * @param  list<literal-string>  $colonnes
     */
    public static function orContains(Builder $requete, array $colonnes, string $terme): void
    {
        foreach ($colonnes as $colonne) {
            $requete->orWhereRaw("lower({$colonne}) like ? escape '!'", [LikePattern::contains($terme)]);
        }
    }
}
