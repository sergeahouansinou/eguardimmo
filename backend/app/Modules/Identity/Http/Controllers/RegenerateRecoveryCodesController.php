<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RegenerateTokenRecoveryCodes;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Http\Resources\RecoveryCodesResource;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Illuminate\Http\Request;

final class RegenerateRecoveryCodesController
{
    public function __invoke(Request $request, RegenerateTokenRecoveryCodes $action): RecoveryCodesResource
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        if (! $jeton instanceof PersonalAccessToken) {
            throw ErrorCode::ReauthenticationTokenRequired->problem();
        }

        return new RecoveryCodesResource($action->handle($user, $jeton));
    }
}
