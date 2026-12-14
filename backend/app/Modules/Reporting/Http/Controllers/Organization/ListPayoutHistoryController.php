<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\PayoutHistoryRequest;
use App\Modules\Reporting\Queries\Funds\PayoutHistory;
use Illuminate\Http\JsonResponse;

final class ListPayoutHistoryController
{
    public function __invoke(PayoutHistoryRequest $request, PayoutHistory $historique): JsonResponse
    {
        return response()->json($historique->of($request->mandant(), $request->perPage(), $request->cursorValue()));
    }
}
