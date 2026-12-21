<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\TwoFactorChangedNotification;
use App\Modules\Identity\Security\PendingTokenTwoFactorSetup;
use App\Modules\Identity\Support\TokenReauthenticationProof;
use App\Modules\Identity\Support\TwoFactorAccountLock;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;
use Laravel\Fortify\Fortify;
use Laravel\Fortify\RecoveryCode;
use SensitiveParameter;

final readonly class ConfirmTokenTwoFactorSetup
{
    private const ANTI_REJEU_TOTP_SECONDES = 150;

    public function __construct(
        private TwoFactorAuthenticationProvider $provider,
        private PendingTokenTwoFactorSetup $attente,
        private RevokeUserCredentials $revocation,
        private RecordAudit $audit,
    ) {}

    /**
     * Les autres jetons et sessions sont révoqués, pas le jeton courant (sinon l'appel qui réussit déconnecterait l'appareil) :
     * il reçoit une preuve par code, puisque le code vient d'être prouvé.
     *
     * @return list<string> codes de secours, rendus une seule fois
     */
    public function handle(User $user, PersonalAccessToken $jeton, #[SensitiveParameter] string $code): array
    {
        $secret = $this->attente->secret($jeton) ?? throw ErrorCode::TwoFactorSetupExpired->problem();

        if (! $this->codeValide($user, $secret, $code)) {
            $this->attente->recordFailure($jeton);
            $this->audit->handle('auth.two_factor.failed', $user->id, ['context' => 'setup_confirmation', 'token_id' => $jeton->id]);

            throw ErrorCode::TwoFactorCodeInvalid->problem();
        }

        $codes = array_values(Collection::times(8, fn (): string => RecoveryCode::generate())->all());
        $compte = DB::transaction(fn (): ?User => $this->activer($user, $jeton, $secret, $codes));

        if ($compte === null) {
            $this->attente->forget($jeton);

            throw ErrorCode::TwoFactorAlreadyEnabled->problem();
        }

        $this->attente->forget($jeton);
        TokenReauthenticationProof::record($jeton, 'totp');
        rescue(fn () => $compte->notify(new TwoFactorChangedNotification(true)));

        return $codes;
    }

    private function codeValide(User $user, #[SensitiveParameter] string $secret, #[SensitiveParameter] string $code): bool
    {
        return $this->provider->verify($secret, $code)
            && Cache::add('identity:totp-utilise:'.$user->id.':'.hash('sha256', $code), true, self::ANTI_REJEU_TOTP_SECONDES);
    }

    /**
     * @param  list<string>  $codes
     */
    private function activer(User $user, PersonalAccessToken $jeton, #[SensitiveParameter] string $secret, #[SensitiveParameter] array $codes): ?User
    {
        $compte = TwoFactorAccountLock::acquire($user);

        if ($compte->hasConfirmedTwoFactor()) {
            return null;
        }

        $compte->forceFill([
            'two_factor_secret' => Fortify::currentEncrypter()->encrypt($secret),
            'two_factor_recovery_codes' => Fortify::currentEncrypter()->encrypt((string) json_encode($codes)),
            'two_factor_confirmed_at' => now(),
        ])->save();

        $this->revocation->handle($compte, 'two_factor_enabled', null, (string) $jeton->id);
        $this->audit->handle('auth.two_factor.enabled', $compte->id, ['channel' => 'mobile', 'token_id' => $jeton->id]);

        return $compte;
    }
}
