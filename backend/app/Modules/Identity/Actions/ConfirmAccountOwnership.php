<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Data\ReauthenticationData;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Http\Middleware\EnsureRecentReauthentication;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use Illuminate\Support\Facades\Cache;

final readonly class ConfirmAccountOwnership
{
    public function __construct(
        private VerifyTwoFactorCode $deuxFacteurs,
        private VerifyIdentityToken $jetonIdentite,
        private CheckAccountPassword $motDePasse,
    ) {}

    /**
     * Preuves acceptées : code 2FA (ou confirmation 2FA récente de la session), mot de passe (ou confirmation récente)
     * pour un compte sans 2FA, id_token d'un fournisseur lié. Avec la 2FA active, le mot de passe seul ne suffit jamais.
     */
    public function handle(User $user, ReauthenticationData $preuve): void
    {
        if ($this->prove($user, $preuve) === null) {
            throw ErrorCode::ReauthenticationRequired->problem();
        }
    }

    /**
     * Méthode qui a établi la preuve (`recent`, `totp`, `recovery_code`, `password`, `provider`), null si aucune ne vaut.
     * `$jeton` : preuve d'un jeton mobile. Les échecs (codes et mot de passe) comptent sur un verrou propre au compte, qui ne bloque
     * pas la connexion de son titulaire, et un fournisseur ne remplace jamais le code d'un compte à 2FA.
     */
    public function prove(User $user, ReauthenticationData $preuve, bool $jeton = false, string $contexte = 'account_deletion'): ?string
    {
        if ($preuve->recentTwoFactorConfirmation) {
            return 'recent';
        }

        if ($this->parDeuxFacteurs($user, $preuve, $jeton)) {
            return $preuve->recoveryCode === null ? EnsureRecentReauthentication::METHODE_TOTP : EnsureRecentReauthentication::METHODE_SECOURS;
        }

        if ($this->parMotDePasse($user, $preuve, $contexte, $jeton)) {
            return TokenReauthenticationProof::METHODE_MOT_DE_PASSE;
        }

        return ! ($jeton && $user->hasConfirmedTwoFactor()) && $this->parFournisseur($user, $preuve) ? TokenReauthenticationProof::METHODE_FOURNISSEUR : null;
    }

    private function parDeuxFacteurs(User $user, ReauthenticationData $preuve, bool $jeton): bool
    {
        if (! $user->hasConfirmedTwoFactor() || ($preuve->code === null && $preuve->recoveryCode === null)) {
            return false;
        }

        return $this->deuxFacteurs->handle($user, $preuve->code, $preuve->recoveryCode, $jeton);
    }

    private function parMotDePasse(User $user, ReauthenticationData $preuve, string $contexte, bool $jeton): bool
    {
        if ($user->hasConfirmedTwoFactor()) {
            return false;
        }

        return $preuve->recentPasswordConfirmation || $this->motDePasse->handle($user, $preuve->password, $contexte, $jeton ? VerifyTwoFactorCode::PREFIXE_CLE_SESSION.$user->id : null);
    }

    private function parFournisseur(User $user, ReauthenticationData $preuve): bool
    {
        if ($preuve->provider === null || $preuve->idToken === null || $preuve->nonce === null) {
            return false;
        }

        $profil = $this->jetonIdentite->handle($preuve->provider, $preuve->idToken, $preuve->nonce);

        $lie = $user->socialIdentities()
            ->where('provider', $profil->provider->value)
            ->where('subject', $profil->subject)
            ->exists();

        return $lie && Cache::add(LoginWithIdentityToken::cleAntiRejeu($preuve->idToken), true, LoginWithIdentityToken::ANTI_REJEU_SECONDES);
    }
}
