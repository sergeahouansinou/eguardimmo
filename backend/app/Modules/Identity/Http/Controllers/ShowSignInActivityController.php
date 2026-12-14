<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Models\User;
use App\Modules\Identity\Queries\SignInActivity;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowSignInActivityController
{
    public function __invoke(Request $request, SignInActivity $activite): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return new JsonResponse(['data' => $activite->of($user)]);
    }
}
