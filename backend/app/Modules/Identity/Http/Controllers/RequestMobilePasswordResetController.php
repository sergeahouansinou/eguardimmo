<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\SendPasswordResetLink;
use App\Modules\Identity\Http\Requests\MobilePasswordResetRequest;
use Illuminate\Http\JsonResponse;

final class RequestMobilePasswordResetController
{
    public function __invoke(MobilePasswordResetRequest $request, SendPasswordResetLink $envoi): JsonResponse
    {
        $envoi->handle((string) $request->string('email'));

        return new JsonResponse(['data' => ['status' => 'sent']], 202);
    }
}
