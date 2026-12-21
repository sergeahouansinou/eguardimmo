<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\ConfirmPasswordReset;
use App\Modules\Identity\Http\Requests\ConfirmMobilePasswordResetRequest;
use Illuminate\Http\JsonResponse;
use Illuminate\Validation\ValidationException;

final class ConfirmMobilePasswordResetController
{
    public function __invoke(ConfirmMobilePasswordResetRequest $request, ConfirmPasswordReset $reinitialisation): JsonResponse
    {
        $reussi = $reinitialisation->handle(
            (string) $request->string('email'),
            (string) $request->string('token'),
            (string) $request->string('password'),
        );

        if (! $reussi) {
            throw ValidationException::withMessages(['email' => [__('passwords.token')]]);
        }

        return new JsonResponse(['data' => ['status' => 'reset']]);
    }
}
