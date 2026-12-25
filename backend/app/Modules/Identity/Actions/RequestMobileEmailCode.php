<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Security\EmailSecondFactorCodes;
use App\Modules\Identity\Security\TwoFactorChallenges;
use Illuminate\Support\Facades\DB;
use SensitiveParameter;

final readonly class RequestMobileEmailCode
{
    public function __construct(
        private TwoFactorChallenges $defis,
        private SendSecondFactorEmailCode $envoi,
        private ResolveMobileChallenge $resolution,
    ) {}

    public function handle(#[SensitiveParameter] string $challenge): bool
    {
        return $this->defis->locked($challenge, fn (): bool => DB::transaction(function () use ($challenge): bool {
            $user = $this->resolution->handle($challenge)[0] ?? null;

            if ($user === null || ! $user->hasConfirmedTwoFactor()) {
                return false;
            }

            $this->envoi->handle($user, LoginChannel::Mobile, $challenge);
            $this->defis->extend($challenge, EmailSecondFactorCodes::DUREE_SECONDES);

            return true;
        })) === true;
    }
}
