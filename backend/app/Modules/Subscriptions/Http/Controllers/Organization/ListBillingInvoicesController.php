<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Http\Controllers\Organization;

use App\Modules\Subscriptions\Gateways\BillingGateway;
use App\Modules\Subscriptions\Http\Resources\Organization\BillingInvoiceResource;
use App\Modules\Subscriptions\Models\Subscription;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListBillingInvoicesController
{
    public function __invoke(BillingGateway $passerelle): AnonymousResourceCollection
    {
        $abonnement = Subscription::query()->first();
        $client = $abonnement?->billing_provider === $passerelle->name() ? $abonnement->provider_customer_id : null;

        return BillingInvoiceResource::collection($client === null ? [] : $passerelle->invoices($client));
    }
}
