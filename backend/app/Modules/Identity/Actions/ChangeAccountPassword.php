<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Models\User;
use Illuminate\Validation\ValidationException;
use SensitiveParameter;

final readonly class ChangeAccountPassword
{
    public function __construct(
        private CheckAccountPassword $motDePasse,
        private UpdatePassword $mise,
    ) {}

    /**
     * Le mot de passe actuel se vérifie sur un compte relu, avec le verrou de preuve du compte (jamais le verrou de connexion par e-mail).
     * Un compte sans mot de passe en définit un avec la seule preuve de réauthentification.
     * Les autres jetons et sessions sont révoqués ; `$jetonCourant` et `$sessionCourante` restent connectés.
     */
    public function handle(User $user, #[SensitiveParameter] ?string $actuel, #[SensitiveParameter] string $nouveau, ?string $sessionCourante, ?string $jetonCourant): void
    {
        $compte = User::query()->findOrFail($user->id);

        if ($compte->password !== null && ! $this->motDePasse->handle($compte, $actuel, 'password_update', VerifyTwoFactorCode::PREFIXE_CLE_SESSION.$compte->id)) {
            throw ValidationException::withMessages(['current_password' => ['Le mot de passe actuel est incorrect.']]);
        }

        $this->mise->handle($compte, $nouveau, $sessionCourante, $jetonCourant);
    }
}
