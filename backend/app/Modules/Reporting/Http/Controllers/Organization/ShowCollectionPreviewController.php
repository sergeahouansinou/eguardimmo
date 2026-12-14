<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\CollectionPreviewRequest;
use App\Modules\Reporting\Queries\Collections\CollectionPreview;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowCollectionPreviewController
{
    public function __invoke(CollectionPreviewRequest $request, CollectionPreview $apercu): JsonResponse
    {
        return response()->json(['data' => $apercu->of(
            $request->string('lease')->value(),
            $request->filled('amount') ? $request->integer('amount') : null,
            $request->filled('received_on') ? CarbonImmutable::parse($request->string('received_on')->value()) : CarbonImmutable::today(),
        )]);
    }
}
