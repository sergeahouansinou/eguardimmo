<?php

declare(strict_types=1);

namespace App\Modules\Identity\Support;

use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;

/**
 * Preuve de réauthentification d'un jeton mobile : clé = identifiant du jeton, durée = fenêtre de la session web.
 * Un jeton révoqué ou renouvelé change d'identifiant : sa preuve ne sert plus à personne.
 */
final class TokenReauthenticationProof
{
    public const METHODE_MOT_DE_PASSE = 'password';

    public const METHODE_FOURNISSEUR = 'provider';

    public static function record(PersonalAccessToken $jeton, string $methode): CarbonImmutable
    {
        $instant = CarbonImmutable::now();

        Cache::put(self::cle($jeton), ['at' => $instant->getTimestamp(), 'method' => $methode], now()->addMinutes(EnsureRecentReauthentication::windowMinutes()));

        return $instant;
    }

    /**
     * Requête authentifiée par un jeton personnel : seule sa preuve compte, jamais celle d'une session portée par la même requête.
     */
    public static function carriesToken(Request $requete): bool
    {
        return self::tokenOf($requete) !== null;
    }

    /**
     * @return array{at: CarbonImmutable, method: string}|null
     */
    public static function current(Request $requete): ?array
    {
        $jeton = self::tokenOf($requete);

        if ($jeton === null) {
            return null;
        }

        $preuve = Cache::get(self::cle($jeton));

        if (! is_array($preuve) || ! is_int($preuve['at'] ?? null) || ! is_string($preuve['method'] ?? null)) {
            return null;
        }

        $instant = CarbonImmutable::createFromTimestamp($preuve['at']);

        if ($instant->addMinutes(EnsureRecentReauthentication::windowMinutes())->isPast()) {
            return null;
        }

        return ['at' => $instant, 'method' => $preuve['method']];
    }

    private static function tokenOf(Request $requete): ?PersonalAccessToken
    {
        $utilisateur = $requete->user();
        $jeton = $utilisateur instanceof User ? $utilisateur->currentAccessToken() : null;

        return $jeton instanceof PersonalAccessToken ? $jeton : null;
    }

    private static function cle(PersonalAccessToken $jeton): string
    {
        return 'identity:token-reauthentication:'.$jeton->id;
    }
}
