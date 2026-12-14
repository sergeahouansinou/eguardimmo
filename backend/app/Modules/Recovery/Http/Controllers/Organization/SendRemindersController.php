<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Controllers\Organization;

use App\Modules\Recovery\Actions\RemindDebtors;
use App\Modules\Recovery\Http\Requests\SendRemindersRequest;
use App\Modules\Recovery\Http\Resources\ReminderBatchResource;
use App\Modules\Recovery\Http\Support\IdempotencyHeader;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class SendRemindersController
{
    public function __invoke(SendRemindersRequest $request, RemindDebtors $relancer): JsonResponse
    {
        $cle = IdempotencyHeader::read($request);
        $resultat = $relancer->handle($request->targets(), $cle, (string) $request->user()?->getAuthIdentifier(), CarbonImmutable::today());

        return (new ReminderBatchResource($resultat['batch']))->response()->setStatusCode($resultat['replayed'] ? 200 : 201);
    }
}
