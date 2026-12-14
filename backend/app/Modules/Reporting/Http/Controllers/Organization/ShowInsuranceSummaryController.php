<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Queries\Registers\InsuranceRegister;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ShowInsuranceSummaryController
{
    public function __invoke(InsuranceRegister $registre): JsonResponse
    {
        return response()->json(['data' => $registre->summary(CarbonImmutable::today())]);
    }
}
