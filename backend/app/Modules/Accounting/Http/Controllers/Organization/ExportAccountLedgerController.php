<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Actions\ExportLedger;
use App\Modules\Accounting\Http\Requests\ExportAccountLedgerRequest;
use App\Modules\Accounting\Support\ExportResponse;
use Illuminate\Http\Response;

final class ExportAccountLedgerController
{
    public function __invoke(ExportAccountLedgerRequest $request, ExportLedger $export): Response
    {
        return ExportResponse::make($export->handle($request->account(), $request->currency(), $request->from(), $request->to(), $request->party(), $request->exportFormat()));
    }
}
