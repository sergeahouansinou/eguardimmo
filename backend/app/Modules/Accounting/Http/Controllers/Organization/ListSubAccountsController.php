<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Http\Requests\ListSubAccountsRequest;
use App\Modules\Accounting\Http\Resources\SubAccountPageResource;
use App\Modules\Accounting\Queries\SubAccounts;
use Illuminate\Http\JsonResponse;

final class ListSubAccountsController
{
    public function __invoke(string $account, ListSubAccountsRequest $request, SubAccounts $comptes): JsonResponse
    {
        $page = $comptes->page($account, $request->currencyCode(), $request->asOf(), $request->search(), $request->side(), $request->integer('page', 1), $request->integer('per_page', 25));

        return (new SubAccountPageResource($page))->response()->header('Cache-Control', 'no-store, private');
    }
}
