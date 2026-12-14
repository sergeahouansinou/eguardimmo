<?php

declare(strict_types=1);

namespace App\Modules\Leases\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Leases\Actions\RemindLeaseInsurances;
use App\Modules\Leases\Http\Requests\RemindInsurancesRequest;
use Illuminate\Http\JsonResponse;

final class RemindInsurancesController
{
    public function __invoke(RemindInsurancesRequest $request, RemindLeaseInsurances $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        return response()->json(['data' => $action->handle($request->leaseIds(), $user)], 202);
    }
}
