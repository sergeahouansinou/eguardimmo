<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Requests\ListInsuranceRegisterRequest;
use App\Modules\Reporting\Queries\Registers\InsuranceRegister;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;

final class ListInsuranceRegisterController
{
    public function __invoke(ListInsuranceRegisterRequest $request, InsuranceRegister $registre): JsonResponse
    {
        return response()->json($registre->of($request->filters(), CarbonImmutable::today()));
    }
}
