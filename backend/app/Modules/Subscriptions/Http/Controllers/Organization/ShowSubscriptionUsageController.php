<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Http\Resources\Organization\UsageLineResource;
use App\Modules\Subscriptions\Queries\SubscriptionUsage;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ShowSubscriptionUsageController
{
    public function __invoke(CurrentOrganization $organisation, SubscriptionUsage $usage): AnonymousResourceCollection
    {
        $lignes = $usage->of($organisation->id()) ?? throw ErrorCode::SubscriptionNotFound->problem();

        return UsageLineResource::collection($lignes);
    }
}
