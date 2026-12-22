<?php

declare(strict_types=1);

namespace App\Modules\Inspections\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Actions\SendInspectionReport;
use App\Modules\Inspections\Http\Requests\SendInspectionReportRequest;
use App\Modules\Inspections\Queries\Inspections;
use Illuminate\Http\JsonResponse;

final class SendInspectionReportController
{
    public function __invoke(string $inspection, SendInspectionReportRequest $request, Inspections $etats, SendInspectionReport $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $action->handle($etats->get($inspection), $user, $request->address());

        return new JsonResponse(['data' => ['sent' => true]], 202);
    }
}
