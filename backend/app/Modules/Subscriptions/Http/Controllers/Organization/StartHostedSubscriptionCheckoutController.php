<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Subscriptions\Actions\StartSubscriptionCheckout;
use App\Modules\Subscriptions\Http\Requests\ChooseBillingPlanRequest;
use Illuminate\Http\JsonResponse;

final class StartHostedSubscriptionCheckoutController
{
    public function __invoke(ChooseBillingPlanRequest $request, StartSubscriptionCheckout $action): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $session = $action->handle($user->email, $request->planCode(), $request->billingInterval(), hosted: true);

        return (new JsonResponse(['data' => ['url' => $session->url]]))->header('Cache-Control', 'no-store, private');
    }
}
