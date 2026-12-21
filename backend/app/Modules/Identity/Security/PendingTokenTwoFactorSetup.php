<?php

declare(strict_types=1);

namespace App\Modules\Identity\Security;

use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Laravel\Fortify\Fortify;
use SensitiveParameter;

/**
 * Secret 2FA en attente d'un jeton mobile (ADR 0045, amendement) : chiffré en cache, lié à l'identifiant du jeton, jamais écrit sur le compte avant confirmation.
 * Un autre jeton du même compte ne le lit ni ne le confirme ; un jeton révoqué perd le sien avec son identifiant.
 */
final class PendingTokenTwoFactorSetup
{
    public const ESSAIS_MAX = 5;

    public function begin(PersonalAccessToken $jeton, #[SensitiveParameter] string $secret): CarbonImmutable
    {
        $expire = CarbonImmutable::now()->addMinutes(self::minutes());

        Cache::put($this->cle($jeton), [
            'secret' => Fortify::currentEncrypter()->encrypt($secret),
            'expires_at' => $expire->getTimestamp(),
        ], $expire);
        Cache::forget($this->cleEssais($jeton));

        return $expire;
    }

    public function secret(PersonalAccessToken $jeton): ?string
    {
        $attente = $this->read($jeton);

        if ($attente === null) {
            return null;
        }

        $secret = Fortify::currentEncrypter()->decrypt($attente['secret']);

        return is_string($secret) ? $secret : null;
    }

    public function expiresAt(PersonalAccessToken $jeton): ?CarbonImmutable
    {
        $attente = $this->read($jeton);

        return $attente === null ? null : CarbonImmutable::createFromTimestamp($attente['expires_at']);
    }

    /**
     * Compte l'échec avant toute comparaison suivante ; au-delà de la limite, le secret est détruit : il faut en demander un neuf.
     */
    public function recordFailure(PersonalAccessToken $jeton): void
    {
        $cle = $this->cleEssais($jeton);
        Cache::add($cle, 0, self::minutes() * 60);

        if ((int) Cache::increment($cle) >= self::ESSAIS_MAX) {
            $this->forget($jeton);
        }
    }

    public function forget(PersonalAccessToken $jeton): void
    {
        Cache::forget($this->cle($jeton));
        Cache::forget($this->cleEssais($jeton));
    }

    public function forgetAllOf(User $user): void
    {
        foreach ($user->tokens()->pluck('id') as $identifiant) {
            Cache::forget($this->cleDe((string) $identifiant));
            Cache::forget($this->cleDe((string) $identifiant).':essais');
        }
    }

    /**
     * @return array{secret: string, expires_at: int}|null
     */
    private function read(PersonalAccessToken $jeton): ?array
    {
        $attente = Cache::get($this->cle($jeton));

        if (! is_array($attente) || ! is_string($attente['secret'] ?? null) || ! is_int($attente['expires_at'] ?? null)) {
            return null;
        }

        return ['secret' => $attente['secret'], 'expires_at' => $attente['expires_at']];
    }

    private function cle(PersonalAccessToken $jeton): string
    {
        return $this->cleDe((string) $jeton->id);
    }

    private function cleEssais(PersonalAccessToken $jeton): string
    {
        return $this->cle($jeton).':essais';
    }

    private function cleDe(string $identifiant): string
    {
        return 'identity:token-two-factor-setup:'.$identifiant;
    }

    private static function minutes(): int
    {
        $minutes = config('identity.two_factor_setup_minutes');

        return is_int($minutes) && $minutes > 0 ? $minutes : 10;
    }
}
