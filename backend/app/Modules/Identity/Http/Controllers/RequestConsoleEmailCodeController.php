<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RequestConsoleEmailCode;
use App\Modules\Identity\Http\Requests\ConsoleEmailCodeRequest;
use App\Modules\Identity\Http\Resources\EmailCodeSentResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Validation\ValidationException;

final class RequestConsoleEmailCodeController
{
    public function __invoke(ConsoleEmailCodeRequest $request, RequestConsoleEmailCode $demande): JsonResponse
    {
        if (! $demande->handle((string) $request->string('email'), (string) $request->string('password'))) {
            throw ValidationException::withMessages(['email' => [__('auth.failed')]]);
        }

        return EmailCodeSentResource::accepted();
    }
}
