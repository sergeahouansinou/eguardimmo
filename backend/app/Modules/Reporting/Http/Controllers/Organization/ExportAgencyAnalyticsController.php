<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Enums\ErrorCode;
use App\Modules\Reporting\Http\Requests\AgencyAnalyticsRequest;
use App\Modules\Reporting\Queries\Agency\AgencyAnalytics;
use App\Modules\Reporting\Support\Csv;
use App\Shared\Audit\RecordAudit;
use Carbon\CarbonImmutable;
use Illuminate\Http\Response;

final class ExportAgencyAnalyticsController
{
    public function __invoke(AgencyAnalyticsRequest $request, AgencyAnalytics $analytique, RecordAudit $audit): Response
    {
        $vue = $analytique->of($request->from(), $request->to(), $request->mandant(), $request->property(), CarbonImmutable::today());
        $lignes = [['mandant', 'lots', 'revenus_minor', 'depenses_minor', 'net_minor', 'devise']];

        foreach ($vue['mandants'] as $m) {
            $lignes[] = [(string) $m['name'], $m['unit_count'], $m['revenue']['amount'], $m['expenses']['amount'], $m['net']['amount'], $vue['currency']];
        }

        if (count($lignes) - 1 > (int) config('reporting.export_max_rows')) {
            throw ErrorCode::ExportTooLarge->problem();
        }

        $audit->handle('reporting.export.generated', metadata: ['type' => 'analytique-agence', 'rows' => count($lignes) - 1]);

        return response(Csv::render($lignes), 200, [
            'Content-Type' => 'text/csv; charset=UTF-8',
            'Content-Disposition' => 'attachment; filename="analytique-'.$vue['from'].'-'.$vue['to'].'.csv"',
            'Cache-Control' => 'no-store, private',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }
}
