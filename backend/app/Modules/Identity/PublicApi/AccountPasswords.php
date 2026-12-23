<?php

declare(strict_types=1);

namespace App\Modules\Identity\PublicApi;

use App\Modules\Identity\Actions\CheckAccountPassword;
use App\Modules\Identity\Actions\VerifyTwoFactorCode;
use App\Modules\Identity\Enums\PasswordCheck;
use App\Modules\Identity\Queries\AccountFiles;
use App\Modules\Identity\Security\AccountLockout;
use SensitiveParameter;

/**
 * Vérifie le mot de passe du compte connecté pour une action sensible, sous le verrou progressif des preuves de session
 * (par compte) et un second verrou par adresse IP : lève 429 `Retry-After` tant qu'un verrou court.
 */
final readonly class AccountPasswords
{
    public function __construct(
        private CheckAccountPassword $mots,
        private AccountFiles $comptes,
        private AccountLockout $verrou,
    ) {}

    public function verify(string $userId, #[SensitiveParameter] string $motDePasse, string $contexte, ?string $ip): PasswordCheck
    {
        $cleIp = 'ip:'.($ip ?? 'inconnue');
        $this->verrou->ensureNotLocked($cleIp);

        $compte = $this->comptes->find($userId);

        if ($compte->password === null) {
            return PasswordCheck::NotSet;
        }

        if ($this->mots->handle($compte, $motDePasse, $contexte, VerifyTwoFactorCode::PREFIXE_CLE_SESSION.$compte->id)) {
            return PasswordCheck::Valid;
        }

        $this->verrou->recordFailure($cleIp);

        return PasswordCheck::Invalid;
    }
}
