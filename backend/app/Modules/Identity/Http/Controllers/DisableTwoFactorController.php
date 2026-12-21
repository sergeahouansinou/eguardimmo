<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\DisableTokenTwoFactor;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

final class DisableTwoFactorController
{
    public function __invoke(Request $request, DisableTokenTwoFactor $action): Response
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        if (! $jeton instanceof PersonalAccessToken) {
            throw ErrorCode::ReauthenticationTokenRequired->problem();
        }

        $action->handle($user, $jeton);

        return response()->noContent();
    }
}
