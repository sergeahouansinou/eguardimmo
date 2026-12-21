<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RevokeOtherDevices;
use App\Modules\Identity\Models\PersonalAccessToken;
use App\Modules\Identity\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class RevokeOtherDevicesController
{
    public function __invoke(Request $request, RevokeOtherDevices $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $jeton = $user->currentAccessToken();

        return response()->json(['data' => ['revoked' => $action->handle($user, $jeton instanceof PersonalAccessToken ? (string) $jeton->id : null)]]);
    }
}
