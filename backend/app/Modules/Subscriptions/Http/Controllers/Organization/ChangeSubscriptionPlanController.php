<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Actions\ChangeSubscriptionPlan;
use App\Modules\Subscriptions\Http\Requests\ChooseBillingPlanRequest;
use App\Modules\Subscriptions\Http\Resources\Organization\SubscriptionResource;

final class ChangeSubscriptionPlanController
{
    public function __invoke(ChooseBillingPlanRequest $request, ChangeSubscriptionPlan $action): SubscriptionResource
    {
        $abonnement = $action->handle($request->planCode(), $request->billingInterval());

        return new SubscriptionResource($abonnement->load('planVersion.plan'));
    }
}
