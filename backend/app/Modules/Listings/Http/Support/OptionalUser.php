<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Support;

use Illuminate\Http\Request;

/**
 * Identifiant du compte d'une lecture publique, si le client en présente un valide ; un jeton absent ou périmé reste un visiteur, jamais une erreur.
 */
final class OptionalUser
{
    public static function id(Request $request): ?string
    {
        $identifiant = $request->user('sanctum')?->getAuthIdentifier();

        return is_string($identifiant) ? $identifiant : null;
    }
}
