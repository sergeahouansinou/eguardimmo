<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Http\Requests\AccountLedgerRequest;
use App\Modules\Accounting\Http\Resources\AccountLedgerResource;
use App\Modules\Accounting\Queries\AccountLedger;
use Illuminate\Http\JsonResponse;

final class ShowAccountLedgerController
{
    public function __invoke(AccountLedgerRequest $request, AccountLedger $livre): JsonResponse
    {
        $donnees = $livre->of($request->account(), $request->currency(), $request->from(), $request->to(), $request->party());

        return (new AccountLedgerResource($donnees))->response()->header('Cache-Control', 'no-store, private');
    }
}
