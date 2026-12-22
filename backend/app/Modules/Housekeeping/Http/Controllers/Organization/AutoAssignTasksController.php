<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Controllers\Organization;

use App\Modules\Housekeeping\Actions\AutoAssignTasks;
use Illuminate\Http\JsonResponse;

final class AutoAssignTasksController
{
    public function __invoke(AutoAssignTasks $repartir): JsonResponse
    {
        return response()->json(['data' => ['assigned' => $repartir->handle()]]);
    }
}
