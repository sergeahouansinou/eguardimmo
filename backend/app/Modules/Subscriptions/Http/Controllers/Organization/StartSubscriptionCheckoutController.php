<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Identity\Models\User;
use App\Modules\Subscriptions\Actions\StartSubscriptionCheckout;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Http\Requests\ChooseBillingPlanRequest;
use Illuminate\Http\JsonResponse;

final class StartSubscriptionCheckoutController
{
    public function __invoke(ChooseBillingPlanRequest $request, StartSubscriptionCheckout $action, BillingGateway $passerelle): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();
        $cle = $passerelle->publishableKey();
        $session = $action->handle($user->email, $request->planCode(), $request->billingInterval());

        return (new JsonResponse(['data' => [
            'provider' => $passerelle->name(),
            'publishable_key' => $cle,
            'client_secret' => $session->clientSecret,
        ]]))->header('Cache-Control', 'no-store, private');
    }
}
