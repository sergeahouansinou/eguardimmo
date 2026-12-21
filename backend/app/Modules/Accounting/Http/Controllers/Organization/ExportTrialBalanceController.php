<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Actions\ExportTrialBalance;
use App\Modules\Accounting\Http\Requests\ExportTrialBalanceRequest;
use App\Modules\Accounting\Support\ExportResponse;
use Illuminate\Http\Response;

final class ExportTrialBalanceController
{
    public function __invoke(ExportTrialBalanceRequest $request, ExportTrialBalance $export): Response
    {
        return ExportResponse::make($export->handle($request->currency(), $request->from(), $request->to(), $request->exportFormat()));
    }
}
