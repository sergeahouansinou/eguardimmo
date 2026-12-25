<?php

declare(strict_types=1);

namespace App\Modules\Identity\Security;

use Closure;
use Illuminate\Support\Facades\Cache;
use SensitiveParameter;

final class TwoFactorChallenges
{
    public const DUREE_SECONDES = 300;

    public const ESSAIS_MAX = 5;

    public const PLAFOND_SECONDES = 1800;

    public function create(string $userId, string $deviceName, #[SensitiveParameter] string $empreinte): string
    {
        $challenge = bin2hex(random_bytes(32));

        Cache::put($this->cle($challenge), ['user_id' => $userId, 'device_name' => $deviceName, 'empreinte' => $empreinte, 'plafond' => now()->getTimestamp() + self::PLAFOND_SECONDES], self::DUREE_SECONDES);
        Cache::put($this->cle($challenge).':essais', 0, self::DUREE_SECONDES);

        return $challenge;
    }

    /**
     * @return array{user_id: string, device_name: string, empreinte: string, plafond: int}|null
     */
    public function find(#[SensitiveParameter] string $challenge): ?array
    {
        $donnees = Cache::get($this->cle($challenge));

        if (! is_array($donnees) || ! is_string($donnees['user_id'] ?? null) || ! is_string($donnees['device_name'] ?? null)
            || ! is_string($donnees['empreinte'] ?? null) || ! is_int($donnees['plafond'] ?? null)) {
            return null;
        }

        return ['user_id' => $donnees['user_id'], 'device_name' => $donnees['device_name'], 'empreinte' => $donnees['empreinte'], 'plafond' => $donnees['plafond']];
    }

    /**
     * @param  Closure(): mixed  $operation
     */
    public function locked(#[SensitiveParameter] string $challenge, Closure $operation): mixed
    {
        return Cache::lock('identity:2fa-challenge-lock:'.hash('sha256', $challenge), 10)->block(5, $operation);
    }

    public function extend(#[SensitiveParameter] string $challenge, int $secondes): void
    {
        $donnees = $this->find($challenge);

        if ($donnees === null) {
            return;
        }

        $secondes = min($secondes, $donnees['plafond'] - now()->getTimestamp());

        if ($secondes <= 0) {
            return;
        }

        Cache::put($this->cle($challenge), $donnees, $secondes);
        Cache::put($this->cle($challenge).':essais', (int) Cache::get($this->cle($challenge).':essais', 0), $secondes);
    }

    public function consume(#[SensitiveParameter] string $challenge): bool
    {
        $consomme = Cache::pull($this->cle($challenge)) !== null;
        Cache::forget($this->cle($challenge).':essais');

        return $consomme;
    }

    public function recordFailure(#[SensitiveParameter] string $challenge): void
    {
        $essais = (int) Cache::increment($this->cle($challenge).':essais');

        if ($essais >= self::ESSAIS_MAX) {
            $this->consume($challenge);
        }
    }

    private function cle(string $challenge): string
    {
        return 'identity:2fa-challenge:'.hash('sha256', $challenge);
    }
}
