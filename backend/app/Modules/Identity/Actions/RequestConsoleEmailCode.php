<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\AccountLockout;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\DB;
use SensitiveParameter;

final readonly class RequestConsoleEmailCode
{
    public function __construct(
        private AttemptPasswordLogin $connexion,
        private SendSecondFactorEmailCode $envoi,
        private AccountLockout $lockout,
        private RecordAudit $audit,
    ) {}

    public function handle(string $email, #[SensitiveParameter] string $password): bool
    {
        $user = $this->connexion->handle($email, $password, LoginChannel::Console);

        if ($user === null) {
            return false;
        }

        if (! $user->isActiveOperator() || ! $user->hasConfirmedTwoFactor()) {
            $this->lockout->recordFailure($user->email);
            $this->audit->handle('auth.console.denied', $user->id);

            return false;
        }

        DB::transaction(function () use ($user): void {
            $compte = User::query()->lockForUpdate()->findOrFail($user->id);

            if ($compte->isSuspended()) {
                throw ErrorCode::AccountSuspended->problem();
            }

            $this->envoi->handle($compte, LoginChannel::Console, $compte->id);
        });

        return true;
    }
}
