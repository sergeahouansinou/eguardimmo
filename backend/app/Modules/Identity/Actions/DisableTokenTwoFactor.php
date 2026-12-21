<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\TwoFactorChangedNotification;
use App\Modules\Identity\Security\PendingTokenTwoFactorSetup;
use App\Modules\Identity\Support\TwoFactorAccountLock;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;

final readonly class DisableTokenTwoFactor
{
    public function __construct(
        private PendingTokenTwoFactorSetup $attente,
        private RevokeUserCredentials $revocation,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, PersonalAccessToken $jeton): void
    {
        $compte = DB::transaction(function () use ($user, $jeton): ?User {
            $compte = TwoFactorAccountLock::acquire($user);

            if (! $compte->hasConfirmedTwoFactor()) {
                return null;
            }

            $compte->forceFill(['two_factor_secret' => null, 'two_factor_recovery_codes' => null, 'two_factor_confirmed_at' => null])->save();
            $this->revocation->handle($compte, 'two_factor_disabled', null, (string) $jeton->id);
            $this->audit->handle('auth.two_factor.disabled', $compte->id, ['channel' => 'mobile', 'token_id' => $jeton->id]);

            return $compte;
        });

        if ($compte === null) {
            throw ErrorCode::TwoFactorNotEnabled->problem();
        }

        $this->attente->forgetAllOf($compte);
        rescue(fn () => $compte->notify(new TwoFactorChangedNotification(false)));
    }
}
