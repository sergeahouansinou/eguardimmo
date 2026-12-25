<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\AccountLockout;
use App\Modules\Identity\Security\EmailSecondFactorCodes;
use App\Shared\Audit\RecordAudit;
use SensitiveParameter;

final readonly class VerifySecondFactorEmailCode
{
    public function __construct(
        private EmailSecondFactorCodes $codes,
        private AccountLockout $lockout,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, LoginChannel $canal, #[SensitiveParameter] string $liaison, #[SensitiveParameter] string $code): bool
    {
        if (! $user->hasConfirmedTwoFactor()) {
            return false;
        }

        $this->lockout->ensureNotLocked($user->email);

        if (! $this->codes->redeem($user->id, $canal, $liaison, $code)) {
            $this->lockout->recordFailure($user->email);
            $this->audit->handle('auth.two_factor.failed', $user->id, ['channel' => $canal->value, 'method' => 'email']);

            return false;
        }

        $this->audit->handle('auth.two_factor.email_used', $user->id, ['channel' => $canal->value]);

        return true;
    }
}
