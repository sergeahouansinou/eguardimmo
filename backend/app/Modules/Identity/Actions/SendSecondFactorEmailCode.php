<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Notifications\SecondFactorEmailCodeNotification;
use App\Modules\Identity\Security\AccountLockout;
use App\Modules\Identity\Security\EmailSecondFactorCodes;
use App\Shared\Audit\RecordAudit;
use SensitiveParameter;

final readonly class SendSecondFactorEmailCode
{
    public function __construct(
        private EmailSecondFactorCodes $codes,
        private AccountLockout $lockout,
        private RecordAudit $audit,
    ) {}

    public function handle(User $user, LoginChannel $canal, #[SensitiveParameter] string $liaison): void
    {
        $this->lockout->ensureNotLocked($user->email);

        $user->notify(new SecondFactorEmailCodeNotification($this->codes->issue($user->id, $canal, $liaison)));
        $this->audit->handle('auth.two_factor.email_sent', $user->id, ['channel' => $canal->value]);
    }
}
