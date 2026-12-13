<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Actions\SetSubscriptionRenewal;
use App\Modules\Subscriptions\Http\Resources\Organization\SubscriptionResource;

final class ResumeSubscriptionController
{
    public function __invoke(SetSubscriptionRenewal $action): SubscriptionResource
    {
        return new SubscriptionResource($action->handle(true)->load('planVersion.plan'));
    }
}
