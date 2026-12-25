<?php

declare(strict_types=1);

namespace App\Modules\Identity\Security;

use App\Modules\Identity\Enums\LoginChannel;
use Closure;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\RateLimiter;
use SensitiveParameter;

final class EmailSecondFactorCodes
{
    public const DUREE_SECONDES = 600;

    public const ESSAIS_MAX = 5;

    public const DELAI_RENVOI_SECONDES = 60;

    public const ENVOIS_MAX_PAR_HEURE = 5;

    /**
     * Compte l'envoi demandé puis rend le code en clair, seule fois où il existe : le cache n'en garde que l'empreinte.
     */
    public function issue(string $userId, LoginChannel $canal, #[SensitiveParameter] string $liaison): string
    {
        $this->compterEnvoi($userId);

        $code = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
        $cle = $this->cle($canal, $liaison);

        $this->sousVerrou($cle, function () use ($cle, $userId, $code): bool {
            $expiration = now()->addSeconds(self::DUREE_SECONDES);

            return Cache::put($cle, ['user_id' => $userId, 'empreinte' => $this->empreinte($code), 'essais' => 0, 'expire' => $expiration->getTimestamp()], $expiration);
        });

        return $code;
    }

    public function redeem(string $userId, LoginChannel $canal, #[SensitiveParameter] string $liaison, #[SensitiveParameter] string $code): bool
    {
        $cle = $this->cle($canal, $liaison);

        return $this->sousVerrou($cle, function () use ($cle, $userId, $code): bool {
            $donnees = Cache::get($cle);

            if (! is_array($donnees) || ($donnees['user_id'] ?? null) !== $userId || ! is_string($donnees['empreinte'] ?? null)
                || ! is_int($donnees['essais'] ?? null) || ! is_int($donnees['expire'] ?? null)) {
                return false;
            }

            if (hash_equals($donnees['empreinte'], $this->empreinte($code))) {
                return Cache::forget($cle);
            }

            $donnees['essais']++;

            if ($donnees['essais'] >= self::ESSAIS_MAX) {
                Cache::forget($cle);
            } else {
                Cache::put($cle, $donnees, Carbon::createFromTimestamp($donnees['expire']));
            }

            return false;
        });
    }

    private function compterEnvoi(string $userId): void
    {
        $minute = 'identity:email-code-minute:'.$userId;
        $heure = 'identity:email-code-heure:'.$userId;

        $this->sousVerrou('identity:email-code-envoi:'.$userId, function () use ($minute, $heure): bool {
            foreach ([[$minute, 1], [$heure, self::ENVOIS_MAX_PAR_HEURE]] as [$cle, $maximum]) {
                if (RateLimiter::tooManyAttempts($cle, $maximum)) {
                    throw new ThrottleRequestsException('Trop d\'envois. Réessayez plus tard.', headers: [
                        'Retry-After' => (string) RateLimiter::availableIn($cle),
                    ]);
                }
            }

            RateLimiter::hit($minute, self::DELAI_RENVOI_SECONDES);
            RateLimiter::hit($heure, 3600);

            return true;
        });
    }

    /**
     * @param  Closure(): bool  $operation
     */
    private function sousVerrou(string $cle, Closure $operation): bool
    {
        return Cache::lock($cle.':verrou', 10)->block(5, $operation) === true;
    }

    private function empreinte(#[SensitiveParameter] string $code): string
    {
        return hash_hmac('sha256', $code, (string) config('app.key'));
    }

    private function cle(LoginChannel $canal, #[SensitiveParameter] string $liaison): string
    {
        return 'identity:email-code:'.$canal->value.':'.hash('sha256', $liaison);
    }
}
