<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\AccountLockout;
use App\Shared\Audit\RecordAudit;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Support\Timebox;
use SensitiveParameter;

final readonly class AttemptPasswordLogin
{
    public const HASH_FACTICE = '$2y$12$rpDCcXmU72aSgWHt59Stm.CLyJqnCJwIAVgCyQJsyjqWEO5PSfd7y';

    private const DUREE_MINIMALE_ECHEC_MICROSECONDES = 350_000;

    public function __construct(
        private AccountLockout $lockout,
        private RecordAudit $audit,
    ) {}

    public function handle(string $email, #[SensitiveParameter] string $password, LoginChannel $canal): ?User
    {
        $email = Str::lower(trim($email));
        $this->lockout->ensureNotLocked($email);

        $user = User::query()->where('email', $email)->first();
        $hash = $user?->password;
        // Les empreintes reprises (coût 10) se vérifient plus vite que la factice (coût 12) : sans plancher de temps, un ancien compte se repère.
        $correspond = (new Timebox)->call(function (Timebox $minuteur) use ($password, $hash): bool {
            $correspond = Hash::check($password, $hash ?? self::HASH_FACTICE);

            if ($correspond && $hash !== null) {
                $minuteur->returnEarly();
            }

            return $correspond;
        }, self::DUREE_MINIMALE_ECHEC_MICROSECONDES);

        if ($user === null || $hash === null || ! $correspond) {
            $this->lockout->recordFailure($email);
            $this->audit->handle('auth.login.failed', null, [
                'channel' => $canal->value,
                'email_hmac' => $this->audit->fingerprint($email),
            ]);

            return null;
        }

        $user->refresh();

        if ($user->isSuspended()) {
            $this->audit->handle('auth.login.denied', $user->id, ['channel' => $canal->value, 'reason' => 'account_suspended']);

            throw ErrorCode::AccountSuspended->problem();
        }

        return $user;
    }
}
