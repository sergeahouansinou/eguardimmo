<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\User;
use App\Modules\Identity\Security\TwoFactorChallenges;
use App\Modules\Identity\Support\PasswordFingerprint;
use SensitiveParameter;

final readonly class ResolveMobileChallenge
{
    public function __construct(private TwoFactorChallenges $defis) {}

    /**
     * À appeler dans une transaction : la ligne du compte reste verrouillée jusqu'à sa fin.
     *
     * @return array{User, string}|null compte et nom de l'appareil
     */
    public function handle(#[SensitiveParameter] string $challenge): ?array
    {
        $defi = $this->defis->find($challenge);
        $user = $defi !== null ? User::query()->lockForUpdate()->find($defi['user_id']) : null;

        if ($defi === null || $user === null) {
            return null;
        }

        if (! hash_equals($defi['empreinte'], PasswordFingerprint::of($user))) {
            $this->defis->consume($challenge);

            return null;
        }

        if ($user->isSuspended()) {
            $this->defis->consume($challenge);

            throw ErrorCode::AccountSuspended->problem();
        }

        return [$user, $defi['device_name']];
    }
}
