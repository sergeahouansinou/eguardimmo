<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Controllers\Organization;

use App\Modules\Maintenance\Actions\DeletePlan;
use Illuminate\Http\Response;

final class DeletePlanController
{
    public function __invoke(string $plan, DeletePlan $action): Response
    {
        $action->handle($plan);

        return response()->noContent();
    }
}
