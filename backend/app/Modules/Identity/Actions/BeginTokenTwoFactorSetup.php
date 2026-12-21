<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Data\TwoFactorSetupData;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\PendingTokenTwoFactorSetup;
use App\Modules\Identity\Support\TwoFactorAccountLock;
use App\Modules\Identity\Support\TwoFactorQrCode;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use Laravel\Fortify\Contracts\TwoFactorAuthenticationProvider;

final readonly class BeginTokenTwoFactorSetup
{
    public function __construct(
        private TwoFactorAuthenticationProvider $provider,
        private PendingTokenTwoFactorSetup $attente,
        private RecordAudit $audit,
    ) {}

    /**
     * Toujours un secret neuf pour ce jeton, jamais celui d'un autre jeton ; rien n'est écrit sur le compte avant la confirmation.
     */
    public function handle(User $user, PersonalAccessToken $jeton): TwoFactorSetupData
    {
        DB::transaction(function () use ($user): void {
            if (TwoFactorAccountLock::acquire($user)->hasConfirmedTwoFactor()) {
                throw ErrorCode::TwoFactorAlreadyEnabled->problem();
            }
        });

        $secret = $this->provider->generateSecretKey();
        $expire = $this->attente->begin($jeton, $secret);
        $uri = $this->provider->qrCodeUrl((string) config('app.name'), $user->email, $secret);

        $this->audit->handle('auth.two_factor.setup_started', $user->id, ['channel' => 'mobile', 'token_id' => $jeton->id]);

        return new TwoFactorSetupData($secret, $uri, TwoFactorQrCode::svg($uri), $expire);
    }
}
