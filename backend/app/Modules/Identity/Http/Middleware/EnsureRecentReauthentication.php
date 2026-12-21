<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Middleware;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

final class EnsureRecentReauthentication
{
    public const CLE_2FA = 'auth.reauthenticated_at';

    public const CLE_MOT_DE_PASSE = 'auth.password_confirmed_at';

    public const CLE_METHODE_2FA = 'auth.reauthenticated_method';

    public const METHODE_TOTP = 'totp';

    public const METHODE_SECOURS = 'recovery_code';

    public const VARIANTE_DEUX_FACTEURS = 'two-factor';

    /**
     * `reauthenticated:two-factor` n'accepte qu'une preuve par code 2FA ou de secours : le mot de passe ne suffit jamais (ADR 0032).
     *
     * @param  Closure(Request): Response  $next
     */
    public function handle(Request $request, Closure $next, ?string $variante = null): Response
    {
        $recente = match ($variante) {
            null => self::isRecent($request),
            self::VARIANTE_DEUX_FACTEURS => self::confirmedRecently($request, self::CLE_2FA),
            default => throw new \InvalidArgumentException('Variante de reauthenticated inconnue.'),
        };

        if (! $recente) {
            throw ErrorCode::ReauthenticationRequired->problem();
        }

        return $next($request);
    }

    public static function isRecent(Request $request): bool
    {
        return self::confirmedRecently($request, self::CLE_2FA) || self::confirmedRecently($request, self::CLE_MOT_DE_PASSE);
    }

    public static function confirmedRecently(Request $request, string $cle): bool
    {
        return self::confirmedUntil($request, $cle) !== null;
    }

    public static function confirmedUntil(Request $request, string $cle): ?CarbonImmutable
    {
        if (TokenReauthenticationProof::carriesToken($request)) {
            $jeton = TokenReauthenticationProof::current($request);

            return $jeton !== null && self::cleSatisfaite($cle, $jeton['method']) ? $jeton['at']->addMinutes(self::windowMinutes()) : null;
        }

        $limite = now()->subMinutes(self::windowMinutes())->getTimestamp();

        if (! $request->hasSession() || (int) $request->session()->get($cle, 0) < $limite) {
            return null;
        }

        return CarbonImmutable::createFromTimestamp((int) $request->session()->get($cle))->addMinutes(self::windowMinutes());
    }

    /**
     * Méthode de la dernière preuve par code (2FA ou secours), session ou jeton ; null sans preuve récente de ce niveau.
     */
    public static function twoFactorMethod(Request $request): ?string
    {
        if (TokenReauthenticationProof::carriesToken($request)) {
            $jeton = TokenReauthenticationProof::current($request);

            return $jeton !== null && in_array($jeton['method'], [self::METHODE_TOTP, self::METHODE_SECOURS], true) ? $jeton['method'] : null;
        }

        if (! self::confirmedRecently($request, self::CLE_2FA)) {
            return null;
        }

        $methode = $request->session()->get(self::CLE_METHODE_2FA);

        return in_array($methode, [self::METHODE_TOTP, self::METHODE_SECOURS], true) ? (string) $methode : null;
    }

    public static function twoFactorConfirmedAt(Request $request): ?CarbonImmutable
    {
        return self::confirmedUntil($request, self::CLE_2FA)?->subMinutes(self::windowMinutes());
    }

    /**
     * Méthode de la dernière preuve récente, de n'importe quel niveau : `totp`, `recovery_code`, `password`, `provider` ou `two_factor`.
     */
    public static function method(Request $request): ?string
    {
        if (TokenReauthenticationProof::carriesToken($request)) {
            return TokenReauthenticationProof::current($request)['method'] ?? null;
        }

        if (self::confirmedRecently($request, self::CLE_2FA)) {
            return self::twoFactorMethod($request) ?? 'two_factor';
        }

        return self::confirmedRecently($request, self::CLE_MOT_DE_PASSE) ? TokenReauthenticationProof::METHODE_MOT_DE_PASSE : null;
    }

    public static function windowMinutes(): int
    {
        $minutes = config('identity.reauthentication_minutes');

        return is_int($minutes) ? $minutes : 10;
    }

    private static function cleSatisfaite(string $cle, string $methode): bool
    {
        return match ($cle) {
            self::CLE_2FA => in_array($methode, [self::METHODE_TOTP, self::METHODE_SECOURS], true),
            self::CLE_MOT_DE_PASSE => in_array($methode, [TokenReauthenticationProof::METHODE_MOT_DE_PASSE, TokenReauthenticationProof::METHODE_FOURNISSEUR], true),
            default => false,
        };
    }
}
