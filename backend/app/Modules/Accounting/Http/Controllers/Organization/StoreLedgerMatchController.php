<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Actions\MatchLedgerLines;
use App\Modules\Accounting\Http\Requests\MatchLedgerLinesRequest;
use App\Modules\Accounting\Http\Resources\LedgerMatchResource;
use Illuminate\Http\JsonResponse;

final class StoreLedgerMatchController
{
    public function __invoke(MatchLedgerLinesRequest $request, MatchLedgerLines $lettrer): JsonResponse
    {
        return (new LedgerMatchResource($lettrer->handle($request->lineIds())))->response()->setStatusCode(201);
    }
}
