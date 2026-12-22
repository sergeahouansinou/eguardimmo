<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Controllers\Marketplace;

use App\Modules\Listings\Actions\SubmitVideoReport;
use App\Modules\Listings\Http\Requests\StoreVideoReportRequest;
use App\Modules\Listings\Http\Resources\VideoReportResource;
use Illuminate\Http\JsonResponse;

final class StoreVideoReportController
{
    public function __invoke(string $ref, StoreVideoReportRequest $request, SubmitVideoReport $signaler): JsonResponse
    {
        $signalement = $signaler->handle((string) $request->user()?->getAuthIdentifier(), $ref, $request->toData());

        return (new VideoReportResource($signalement))->response()->setStatusCode(201);
    }
}
