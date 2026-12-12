<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Enums\ErrorCode;
use App\Modules\Subscriptions\Http\Resources\Organization\SubscriptionResource;
use App\Modules\Subscriptions\Queries\SubscriptionRecords;
use App\Shared\Tenancy\CurrentOrganization;

final class ShowSubscriptionController
{
    public function __invoke(CurrentOrganization $organisation, SubscriptionRecords $abonnements): SubscriptionResource
    {
        $abonnement = $abonnements->forOrganization($organisation->id());

        if ($abonnement === null) {
            throw ErrorCode::SubscriptionNotFound->problem();
        }

        $abonnement->load('planVersion.plan');

        return new SubscriptionResource($abonnement);
    }
}
