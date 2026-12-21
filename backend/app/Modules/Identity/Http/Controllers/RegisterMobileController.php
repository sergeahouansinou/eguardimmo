<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RegisterUser;
use App\Modules\Identity\Http\Requests\RegisterRequest;
use Illuminate\Http\JsonResponse;

final class RegisterMobileController
{
    public function __invoke(RegisterRequest $request, RegisterUser $inscription): JsonResponse
    {
        $inscription->handle($request->toData());

        return new JsonResponse(['data' => ['status' => 'registered']], 201);
    }
}
