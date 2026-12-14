<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Queries\QuoteSubmission;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowQuoteSubmissionController
{
    public function __invoke(string $quote, QuoteSubmission $soumission): JsonResponse
    {
        return response()->json(['data' => $soumission->of($quote, CarbonImmutable::today())]);
    }
}
