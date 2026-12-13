<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Http\Resources\Organization\BillingPlanResource;
use App\Modules\Subscriptions\Models\PlanVersion;
use App\Modules\Subscriptions\Models\Subscription;
use App\Modules\Subscriptions\Queries\PurchasablePlans;
use App\Modules\Subscriptions\Support\BillingCurrencies;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ListBillingPlansController
{
    public function __invoke(Request $request, PurchasablePlans $plans, BillingGateway $passerelle, BillingCurrencies $devises): JsonResponse
    {
        $abonnement = Subscription::query()->first() ?? throw ErrorCode::SubscriptionNotFound->problem();
        $devise = $abonnement->currency;

        return new JsonResponse([
            'data' => $plans->forCurrency($devise)->map(fn (PlanVersion $v): array => (new BillingPlanResource($v, $devise))->resolve($request))->all(),
            'meta' => [
                'currency' => $devise,
                'online_payment' => $passerelle->name() !== 'none' && $devises->payable($abonnement),
            ],
        ]);
    }
}
