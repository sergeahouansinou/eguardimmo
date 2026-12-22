<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Controllers\Tenant;

use App\Modules\Payments\Http\Requests\ListMyOnlinePaymentsRequest;
use App\Modules\Payments\Http\Resources\TenantOnlinePaymentHistoryResource;
use App\Modules\Payments\Queries\OnlinePayments;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

final class ListMyOnlinePaymentsController
{
    public function __invoke(ListMyOnlinePaymentsRequest $request, OnlinePayments $paiements): AnonymousResourceCollection
    {
        $page = $paiements->pageForPayer((string) $request->user()?->getAuthIdentifier(), $request->perPage(), $request->cursorValue());

        return TenantOnlinePaymentHistoryResource::collection($page->items())->additional(['meta' => ['has_more' => $page->hasMorePages(), 'next_cursor' => $page->nextCursor()?->encode()]]);
    }
}
