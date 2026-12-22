<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\SubmitAgencyReport;
use App\Modules\Listings\Http\Requests\StoreAgencyReportRequest;
use App\Modules\Listings\Http\Resources\ReportResource;
use Illuminate\Http\JsonResponse;

final class StoreAgencyReportController
{
    public function __invoke(string $ref, StoreAgencyReportRequest $request, SubmitAgencyReport $signaler): JsonResponse
    {
        $signalement = $signaler->handle((string) $request->user()?->getAuthIdentifier(), $ref, $request->toData());

        return (new ReportResource($signalement))->response()->setStatusCode(201);
    }
}
