<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RequestMobileEmailCode;
use App\Modules\Identity\Http\Requests\MobileEmailCodeRequest;
use App\Modules\Identity\Http\Resources\EmailCodeSentResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Validation\ValidationException;

final class RequestMobileEmailCodeController
{
    public function __invoke(MobileEmailCodeRequest $request, RequestMobileEmailCode $demande): JsonResponse
    {
        if (! $demande->handle((string) $request->string('challenge'))) {
            throw ValidationException::withMessages(['challenge' => ['Défi expiré. Reconnectez-vous.']]);
        }

        return EmailCodeSentResource::accepted();
    }
}
