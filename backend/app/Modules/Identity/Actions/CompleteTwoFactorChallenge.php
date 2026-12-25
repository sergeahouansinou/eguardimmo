<?php

declare(strict_types=1);

namespace App\Modules\Identity\Actions;

use App\Modules\Identity\Enums\LoginChannel;
use App\Modules\Identity\Security\TwoFactorChallenges;
use Illuminate\Support\Facades\DB;
use SensitiveParameter;

final readonly class CompleteTwoFactorChallenge
{
    public function __construct(
        private TwoFactorChallenges $defis,
        private ResolveMobileChallenge $resolution,
        private VerifyTwoFactorCode $verification,
        private VerifySecondFactorEmailCode $verificationParEmail,
        private IssueMobileToken $jetons,
    ) {}

    public function handle(#[SensitiveParameter] string $challenge, #[SensitiveParameter] ?string $code, #[SensitiveParameter] ?string $codeDeSecours, #[SensitiveParameter] ?string $codeParEmail = null): ?string
    {
        $resultat = $this->defis->locked($challenge, fn (): ?string => DB::transaction(function () use ($challenge, $code, $codeDeSecours, $codeParEmail): ?string {
            $resolu = $this->resolution->handle($challenge);

            if ($resolu === null) {
                return null;
            }

            [$user, $appareil] = $resolu;

            if ($codeParEmail !== null) {
                if (! $this->verificationParEmail->handle($user, LoginChannel::Mobile, $challenge, $codeParEmail)) {
                    return null;
                }
            } elseif (! $this->verification->handle($user, $code, $codeDeSecours)) {
                $this->defis->recordFailure($challenge);

                return null;
            }

            if (! $this->defis->consume($challenge)) {
                return null;
            }

            return $this->jetons->handle($user, $appareil);
        }));

        return is_string($resultat) ? $resultat : null;
    }
}
