<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Support\TwoFactorAccountLock;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Laravel\Fortify\Fortify;
use Laravel\Fortify\RecoveryCode;

final readonly class RegenerateTokenRecoveryCodes
{
    public function __construct(private RecordAudit $audit) {}

    /**
     * @return list<string> les anciens codes ne valent plus ; les nouveaux ne sont rendus qu'ici
     */
    public function handle(User $user, PersonalAccessToken $jeton): array
    {
        $codes = array_values(Collection::times(8, fn (): string => RecoveryCode::generate())->all());

        $ecrit = DB::transaction(function () use ($user, $jeton, $codes): bool {
            $compte = TwoFactorAccountLock::acquire($user);

            if (! $compte->hasConfirmedTwoFactor()) {
                return false;
            }

            $compte->forceFill(['two_factor_recovery_codes' => Fortify::currentEncrypter()->encrypt((string) json_encode($codes))])->save();
            $this->audit->handle('auth.two_factor.recovery_regenerated', $compte->id, ['channel' => 'mobile', 'token_id' => $jeton->id]);

            return true;
        });

        return $ecrit ? $codes : throw ErrorCode::TwoFactorNotEnabled->problem();
    }
}
