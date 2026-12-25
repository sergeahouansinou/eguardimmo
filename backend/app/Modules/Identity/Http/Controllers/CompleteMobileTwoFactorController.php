<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\CompleteTwoFactorChallenge;
use App\Modules\Identity\Data\MobileLoginResult;
use App\Modules\Identity\Http\Requests\MobileTwoFactorRequest;
use App\Modules\Identity\Http\Resources\MobileLoginResource;
use App\Modules\Identity\Security\TwoFactorChallenges;
use Illuminate\Http\JsonResponse;
use Illuminate\Validation\ValidationException;

final class CompleteMobileTwoFactorController
{
    public function __invoke(MobileTwoFactorRequest $request, CompleteTwoFactorChallenge $defi, TwoFactorChallenges $defis): JsonResponse
    {
        $challenge = (string) $request->string('challenge');

        $jeton = $defi->handle($challenge, $request->code(), $request->recoveryCode(), $request->emailCode());

        if ($jeton === null && $request->emailCode() !== null && $defis->find($challenge) === null) {
            throw ValidationException::withMessages(['challenge' => ['Défi expiré. Reconnectez-vous.']]);
        }

        if ($jeton === null) {
            throw ValidationException::withMessages(['code' => ['Code invalide ou défi expiré.']]);
        }

        return (new MobileLoginResource(MobileLoginResult::token($jeton)))->response()->setStatusCode(201);
    }
}
