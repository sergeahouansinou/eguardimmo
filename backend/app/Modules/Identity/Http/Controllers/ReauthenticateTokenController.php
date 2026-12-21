<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\ReauthenticateToken;
use App\Modules\Identity\Enums\ErrorCode;
use App\Modules\Identity\Http\Requests\ReauthenticateTokenRequest;
use App\Modules\Identity\Http\Resources\TokenReauthenticationResource;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;

final class ReauthenticateTokenController
{
    public function __invoke(ReauthenticateTokenRequest $request, ReauthenticateToken $action): TokenReauthenticationResource
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        if (! $jeton instanceof PersonalAccessToken) {
            throw ErrorCode::ReauthenticationTokenRequired->problem();
        }

        return new TokenReauthenticationResource($action->handle($user, $jeton, $request->toData()));
    }
}
