<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\SubmitReport;
use App\Modules\Listings\Http\Requests\StoreReportRequest;
use App\Modules\Listings\Http\Resources\ReportResource;
use Illuminate\Http\JsonResponse;

final class StoreReportController
{
    public function __invoke(string $ref, StoreReportRequest $request, SubmitReport $signaler): JsonResponse
    {
        $signalement = $signaler->handle((string) $request->user()?->getAuthIdentifier(), $ref, $request->toData());

        return (new ReportResource($signalement))->response()->setStatusCode(201);
    }
}
