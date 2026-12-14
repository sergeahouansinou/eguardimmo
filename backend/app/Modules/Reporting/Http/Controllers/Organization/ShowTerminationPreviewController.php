<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\TerminationPreviewRequest;
use App\Modules\Reporting\Queries\Agency\TerminationPreview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowTerminationPreviewController
{
    public function __invoke(TerminationPreviewRequest $request, string $mandate, TerminationPreview $apercu): JsonResponse
    {
        return response()->json(['data' => $apercu->of($mandate, $request->noticeGivenOn(), $request->effectiveOn(), CarbonImmutable::today())]);
    }
}
