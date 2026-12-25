<?php

declare(strict_types=1);

namespace App\Modules\Identity\Http\Controllers;

use App\Modules\Identity\Actions\RequestWebEmailCode;
use App\Modules\Identity\Http\Resources\EmailCodeSentResource;
use App\Modules\Identity\Support\PendingWebChallenge;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class RequestWebEmailCodeController
{
    public function __invoke(Request $request, RequestWebEmailCode $demande): JsonResponse
    {
        $demande->handle(PendingWebChallenge::user($request->session()), $request->session());

        return EmailCodeSentResource::accepted();
    }
}
