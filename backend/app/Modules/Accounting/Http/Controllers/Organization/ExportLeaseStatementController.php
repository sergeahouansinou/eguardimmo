<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Controllers\Organization;

use App\Modules\Accounting\Actions\ExportLeaseStatement;
use App\Modules\Accounting\Http\Requests\ExportLeaseStatementRequest;
use App\Modules\Accounting\Support\ExportResponse;
use Illuminate\Http\Response;

final class ExportLeaseStatementController
{
    public function __invoke(string $lease, ExportLeaseStatementRequest $request, ExportLeaseStatement $export): Response
    {
        return ExportResponse::make($export->handle($lease, $request->currency(), $request->from(), $request->to(), $request->exportFormat()));
    }
}
