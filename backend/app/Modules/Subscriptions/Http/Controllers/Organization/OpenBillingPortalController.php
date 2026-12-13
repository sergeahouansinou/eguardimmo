<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Actions\OpenBillingPortal;
use Illuminate\Http\JsonResponse;

final class OpenBillingPortalController
{
    public function __invoke(OpenBillingPortal $action): JsonResponse
    {
        return (new JsonResponse(['data' => ['url' => $action->handle()]]))->header('Cache-Control', 'no-store, private');
    }
}
