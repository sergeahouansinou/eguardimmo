<?php

declare(strict_types=1);

use App\Modules\Reporting\Http\Controllers\Console\ShowConsoleOverviewController;
use App\Modules\Reporting\Http\Controllers\Organization\DiscardReportController;
use App\Modules\Reporting\Http\Controllers\Organization\DownloadAttestationPdfController;
use App\Modules\Reporting\Http\Controllers\Organization\DownloadReportPdfController;
use App\Modules\Reporting\Http\Controllers\Organization\ExportAgencyAnalyticsController;
use App\Modules\Reporting\Http\Controllers\Organization\ExportFinanceController;
use App\Modules\Reporting\Http\Controllers\Organization\ExportReportLinesController;
use App\Modules\Reporting\Http\Controllers\Organization\GenerateReportController;
use App\Modules\Reporting\Http\Controllers\Organization\IssueAttestationController;
use App\Modules\Reporting\Http\Controllers\Organization\ListAgencyMandatesController;
use App\Modules\Reporting\Http\Controllers\Organization\ListAttestationsController;
use App\Modules\Reporting\Http\Controllers\Organization\ListContactRegisterController;
use App\Modules\Reporting\Http\Controllers\Organization\ListDocumentRegisterController;
use App\Modules\Reporting\Http\Controllers\Organization\ListInsuranceRegisterController;
use App\Modules\Reporting\Http\Controllers\Organization\ListMandantsController;
use App\Modules\Reporting\Http\Controllers\Organization\ListNoticesController;
use App\Modules\Reporting\Http\Controllers\Organization\ListPayoutHistoryController;
use App\Modules\Reporting\Http\Controllers\Organization\ListPortfolioController;
use App\Modules\Reporting\Http\Controllers\Organization\ListReportsController;
use App\Modules\Reporting\Http\Controllers\Organization\ListTenancyInspectionsController;
use App\Modules\Reporting\Http\Controllers\Organization\ListTenancyLeasesController;
use App\Modules\Reporting\Http\Controllers\Organization\ListTenantsController;
use App\Modules\Reporting\Http\Controllers\Organization\PublishReportController;
use App\Modules\Reporting\Http\Controllers\Organization\RectifyReportController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowAgencyAlertsController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowAgencyAnalyticsController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowAgencyKpisController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowAgencyPayoutsController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowAgingController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowBatchSummaryController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowClosingChecklistController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowCollectionPreviewController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowCollectionsController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowFeesOverviewController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowForecastController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowInsuranceSummaryController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowLandlordHomeController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowMandantOverviewController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowMandantPayoutController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowMandantStatementController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowMandateOverviewController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowOccupancyController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowPayoutsBoardController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowPortfolioUnitController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowProfitabilityController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowReportController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowReportsBoardController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowRevenueExpensesController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowTenancyLeaseController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowTenantController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowTerminationPreviewController;
use App\Modules\Reporting\Http\Controllers\Organization\ShowTrustBalancesController;
use App\Modules\Reporting\Http\Controllers\Organization\StoreReportsController;
use App\Modules\Reporting\Http\Controllers\Organization\UnscheduleReportController;
use App\Modules\Reporting\Http\Controllers\Organization\UpdateForecastAssumptionsController;
use App\Modules\Reporting\Http\Controllers\Organization\UpdateReportController;
use App\Modules\Reporting\Http\Controllers\Owner\DownloadOwnerReportPdfController;
use App\Modules\Reporting\Http\Controllers\Owner\ListOwnerPayoutsController;
use App\Modules\Reporting\Http\Controllers\Owner\ListOwnerReportsController;
use App\Modules\Reporting\Http\Controllers\Owner\MarkOwnerReportReadController;
use App\Modules\Reporting\Http\Controllers\Owner\ShowOwnerHomeController;
use App\Modules\Reporting\Http\Controllers\Owner\ShowOwnerRentController;
use App\Modules\Reporting\Http\Controllers\Owner\ShowOwnerReportController;
use App\Modules\Reporting\Http\Controllers\Owner\ShowOwnerStatementController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::middleware(['organization:owner,admin,manager,accountant', 'entitled:reporting', 'throttle:120,1,reporting-cartes'])->group(function (): void {
        Route::get('/home/landlord', ShowLandlordHomeController::class)->name('reporting.home.landlord');
        Route::get('/finance/aging', ShowAgingController::class)->name('reporting.finance.aging');
        Route::get('/finance/revenue-expenses', ShowRevenueExpensesController::class)->name('reporting.finance.revenueExpenses');
        Route::get('/finance/occupancy', ShowOccupancyController::class)->name('reporting.finance.occupancy');
    });

    Route::middleware(['organization:owner,admin,manager,accountant', 'entitled:reporting', 'reporting.landlord', 'throttle:120,1,reporting-finance-bailleur'])->group(function (): void {
        Route::get('/finance/profitability', ShowProfitabilityController::class)->name('reporting.finance.profitability');
        Route::get('/finance/forecast', ShowForecastController::class)->name('reporting.finance.forecast');
    });

    Route::middleware(['organization:owner,admin,accountant', 'entitled:reporting', 'reporting.landlord', 'throttle:60,1,reporting-hypotheses'])->group(function (): void {
        Route::put('/finance/forecast/assumptions', UpdateForecastAssumptionsController::class)->name('reporting.forecast.assumptions');
    });

    Route::middleware(['organization:owner,admin,accountant', 'entitled:reporting', 'reporting.landlord', 'throttle:10,1,reporting-export-finance'])->group(function (): void {
        Route::get('/exports/{type}', ExportFinanceController::class)->name('reporting.finance.exports');
    });

    Route::middleware(['organization:owner,admin,manager,accountant', 'entitled:reporting', 'reporting.agency', 'throttle:120,1,reporting-cartes-agence'])->group(function (): void {
        Route::get('/home/agency-kpis', ShowAgencyKpisController::class)->name('reporting.home.agencyKpis');
        Route::get('/home/agency-payouts', ShowAgencyPayoutsController::class)->name('reporting.home.agencyPayouts');
        Route::get('/home/agency-alerts', ShowAgencyAlertsController::class)->name('reporting.home.agencyAlerts');
    });

    Route::middleware(['organization:owner,admin,manager,accountant', 'entitled:reporting', 'reporting.agency:jurisdiction'])->group(function (): void {
        Route::middleware('throttle:120,1,reporting-lecture')->group(function (): void {
            Route::get('/management-reports', ListReportsController::class)->name('reporting.reports.index');
            Route::get('/management-reports/overview', ShowReportsBoardController::class)->name('reporting.reports.overview');
            Route::get('/management-reports/{report}', ShowReportController::class)->whereUuid('report')->name('reporting.reports.show');
            Route::get('/mandants/{mandant}/statement', ShowMandantStatementController::class)->whereUuid('mandant')->name('reporting.mandants.statement');
        });

        Route::middleware('throttle:60,1,reporting-ecriture')->group(function (): void {
            Route::post('/management-reports', StoreReportsController::class)->name('reporting.reports.store');
            Route::patch('/management-reports/{report}', UpdateReportController::class)->whereUuid('report')->name('reporting.reports.update');
            Route::post('/management-reports/{report}/generate', GenerateReportController::class)->whereUuid('report')->name('reporting.reports.generate');
            Route::post('/management-reports/{report}/discard', DiscardReportController::class)->whereUuid('report')->name('reporting.reports.discard');
        });

        Route::middleware('throttle:60,1,reporting-pdf')->get('/management-reports/{report}/pdf', DownloadReportPdfController::class)->whereUuid('report')->name('reporting.reports.pdf');
    });

    Route::middleware(['organization:owner,admin,manager', 'entitled:reporting', 'reporting.agency:jurisdiction', 'throttle:60,1,reporting-publication'])->group(function (): void {
        Route::post('/management-reports/{report}/publish', PublishReportController::class)->whereUuid('report')->name('reporting.reports.publish');
        Route::delete('/management-reports/{report}/schedule', UnscheduleReportController::class)->whereUuid('report')->name('reporting.reports.unschedule');
        Route::post('/management-reports/{report}/rectify', RectifyReportController::class)->whereUuid('report')->name('reporting.reports.rectify');
    });

    Route::middleware(['organization:owner,admin,accountant', 'entitled:reporting', 'reporting.agency:jurisdiction', 'two-factor', 'throttle:10,1,reporting-export'])->group(function (): void {
        Route::get('/management-reports/{report}/lines.csv', ExportReportLinesController::class)->whereUuid('report')->name('reporting.reports.lines');
    });
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization', 'throttle:composed-lists'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::get('/portfolio', ListPortfolioController::class)->name('reporting.portfolio.index');
    Route::get('/portfolio/{unit}', ShowPortfolioUnitController::class)->whereUuid('unit')->name('reporting.portfolio.show');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization', 'entitled:mandates', 'reporting.agency', 'throttle:composed-lists'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::get('/mandants', ListMandantsController::class)->name('reporting.mandants.index');
    Route::get('/mandants/{mandant}', ShowMandantOverviewController::class)->whereUuid('mandant')->name('reporting.mandants.show');
    Route::get('/mandates', ListAgencyMandatesController::class)->name('reporting.mandates.index');
    Route::get('/mandates/{mandate}', ShowMandateOverviewController::class)->whereUuid('mandate')->name('reporting.mandates.show');
    Route::get('/mandates/{mandate}/termination-preview', ShowTerminationPreviewController::class)->whereUuid('mandate')->name('reporting.mandates.termination');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::middleware(['organization', 'throttle:composed-lists'])->group(function (): void {
        Route::get('/tenants', ListTenantsController::class)->name('reporting.tenants.index');
        Route::get('/tenants/{party}', ShowTenantController::class)->whereUuid('party')->name('reporting.tenants.show');
        Route::get('/leases', ListTenancyLeasesController::class)->name('reporting.leases.index');
        Route::get('/leases/{lease}', ShowTenancyLeaseController::class)->whereUuid('lease')->name('reporting.leases.show');
    });

    Route::middleware(['organization:owner,admin,manager', 'throttle:120,1,reporting-location-equipe'])->group(function (): void {
        Route::get('/notices', ListNoticesController::class)->name('reporting.notices.index');
        Route::get('/inspections', ListTenancyInspectionsController::class)->name('reporting.inspections.index');
    });
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization:owner,admin,manager,accountant', 'reporting.agency', 'entitled:owner_funds', 'throttle:composed-lists'])->prefix('org/{organization}/reporting/funds')->group(function (): void {
    Route::get('/payouts', ShowPayoutsBoardController::class)->name('reporting.funds.payouts');
    Route::get('/payouts/history', ListPayoutHistoryController::class)->name('reporting.funds.history');
    Route::get('/payouts/mandants/{mandant}', ShowMandantPayoutController::class)->whereUuid('mandant')->name('reporting.funds.mandant');
    Route::get('/payouts/batches/{batch}', ShowBatchSummaryController::class)->whereUuid('batch')->name('reporting.funds.batch');
    Route::get('/fees', ShowFeesOverviewController::class)->name('reporting.funds.fees');
    Route::get('/trust', ShowTrustBalancesController::class)->name('reporting.funds.trust');
    Route::get('/closing', ShowClosingChecklistController::class)->name('reporting.funds.closing');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization:owner,admin,manager,accountant', 'reporting.agency', 'entitled:rent', 'throttle:composed-lists'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::get('/collections', ShowCollectionsController::class)->name('reporting.collections.index');
    Route::get('/collections/preview', ShowCollectionPreviewController::class)->name('reporting.collections.preview');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::middleware(['organization', 'throttle:composed-lists'])->group(function (): void {
        Route::get('/contacts', ListContactRegisterController::class)->name('reporting.contacts.index');
    });

    Route::middleware(['organization', 'entitled:documents', 'throttle:composed-lists'])->group(function (): void {
        Route::get('/documents', ListDocumentRegisterController::class)->name('reporting.documents.index');
    });

    Route::middleware(['organization:owner,admin,manager', 'throttle:composed-lists'])->group(function (): void {
        Route::get('/insurances', ListInsuranceRegisterController::class)->name('reporting.insurances.index');
        Route::get('/insurances/summary', ShowInsuranceSummaryController::class)->name('reporting.insurances.summary');
    });
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization:owner,admin,manager,accountant', 'reporting.agency', 'entitled:reporting', 'entitled:mandates', 'throttle:composed-lists'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::get('/agency-analytics', ShowAgencyAnalyticsController::class)->name('reporting.agencyAnalytics.show');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization:owner,admin,accountant', 'reporting.agency', 'entitled:reporting', 'entitled:mandates', 'throttle:composed-lists'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::get('/agency-analytics/export', ExportAgencyAnalyticsController::class)->name('reporting.agencyAnalytics.export');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:organization', 'reporting.private', 'organization:owner,admin,manager', 'entitled:reporting'])->prefix('org/{organization}/reporting')->group(function (): void {
    Route::middleware('throttle:composed-lists')->group(function (): void {
        Route::get('/attestations', ListAttestationsController::class)->name('reporting.attestations.index');
        Route::get('/leases/{lease}/attestations', ListAttestationsController::class)->whereUuid('lease')->name('reporting.attestations.lease');
    });

    Route::post('/leases/{lease}/attestations', IssueAttestationController::class)->whereUuid('lease')->middleware('throttle:10,1,reporting-attestation')->name('reporting.attestations.store');
    Route::get('/attestations/{attestation}/pdf', DownloadAttestationPdfController::class)->whereUuid('attestation')->middleware('throttle:60,1,reporting-attestation-pdf')->name('reporting.attestations.pdf');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:owner', 'verified', 'throttle:60,1,owner-reads'])->prefix('owner')->group(function (): void {
    Route::get('/home', ShowOwnerHomeController::class)->name('reporting.owner.home');
    Route::get('/statement', ShowOwnerStatementController::class)->name('reporting.owner.statement');
    Route::get('/management-reports', ListOwnerReportsController::class)->name('reporting.owner.reports.index');
    Route::get('/management-reports/{report}', ShowOwnerReportController::class)->whereUuid('report')->name('reporting.owner.reports.show');
    Route::get('/payouts', ListOwnerPayoutsController::class)->name('reporting.owner.payouts.index');
    Route::get('/rent/{month}', ShowOwnerRentController::class)->where('month', '(19|20)\d{2}-(0[1-9]|1[0-2])')->name('reporting.owner.rent.show');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:owner', 'verified', 'throttle:30,1,owner-downloads'])->prefix('owner')->group(function (): void {
    Route::get('/management-reports/{report}/pdf', DownloadOwnerReportPdfController::class)->whereUuid('report')->name('reporting.owner.reports.pdf');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'space:owner', 'verified', 'throttle:60,1,owner-report-read'])->prefix('owner')->group(function (): void {
    Route::post('/management-reports/{report}/read', MarkOwnerReportReadController::class)->whereUuid('report')->name('reporting.owner.reports.read');
});

Route::middleware(['auth:sanctum', 'space:operator', 'operator:admin,support,compliance,billing', 'reporting.private', 'throttle:console-read'])->prefix('console')->group(function (): void {
    Route::get('/overview', ShowConsoleOverviewController::class)->name('reporting.console.overview');
});
