<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\BeginTokenTwoFactorSetup;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Http\Resources\TwoFactorSetupResource;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Request;

final class StartTwoFactorSetupController
{
    public function __invoke(Request $request, BeginTokenTwoFactorSetup $action): TwoFactorSetupResource
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        if (! $jeton instanceof PersonalAccessToken) {
            throw ErrorCode::ReauthenticationTokenRequired->problem();
        }

        return new TwoFactorSetupResource($action->handle($user, $jeton));
    }
}
