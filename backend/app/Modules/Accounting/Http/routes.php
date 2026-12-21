<?php

declare(strict_types=1);

use App\Modules\Accounting\Http\Controllers\Organization\DestroyLedgerMatchController;
use App\Modules\Accounting\Http\Controllers\Organization\ExportAccountLedgerController;
use App\Modules\Accounting\Http\Controllers\Organization\ExportLeaseStatementController;
use App\Modules\Accounting\Http\Controllers\Organization\ExportTrialBalanceController;
use App\Modules\Accounting\Http\Controllers\Organization\ListAccountsController;
use App\Modules\Accounting\Http\Controllers\Organization\ListEntriesController;
use App\Modules\Accounting\Http\Controllers\Organization\ListJournalLinesController;
use App\Modules\Accounting\Http\Controllers\Organization\ListLeaseMovementsController;
use App\Modules\Accounting\Http\Controllers\Organization\ListPeriodsController;
use App\Modules\Accounting\Http\Controllers\Organization\ListSubAccountsController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowAccountLedgerController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowEntryController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowLeaseStatementController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowLedgerSummaryController;
use App\Modules\Accounting\Http\Controllers\Organization\StoreLedgerMatchController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,accountant'])->prefix('org/{organization}/accounting')->group(function (): void {
    Route::get('/accounts', ListAccountsController::class)->name('accounting.accounts.index');
    Route::get('/entries', ListEntriesController::class)->name('accounting.entries.index');
    Route::get('/entries/{entry}', ShowEntryController::class)->whereUuid('entry')->name('accounting.entries.show');
    Route::get('/leases/{lease}/statement', ShowLeaseStatementController::class)->whereUuid('lease')->name('accounting.leases.statement');
    Route::get('/ledger', ShowAccountLedgerController::class)->middleware('throttle:60,1,accounting-ledger')->name('accounting.ledger.show');
    Route::post('/ledger/matches', StoreLedgerMatchController::class)->middleware('throttle:60,1,accounting-matches')->name('accounting.ledger.matches.store');
    Route::delete('/ledger/matches/{match}', DestroyLedgerMatchController::class)->whereUuid('match')->middleware('throttle:60,1,accounting-matches')->name('accounting.ledger.matches.destroy');

    Route::middleware('throttle:10,1,accounting-export')->group(function (): void {
        Route::get('/ledger/export', ExportAccountLedgerController::class)->name('accounting.ledger.export');
        Route::get('/accounts/export', ExportTrialBalanceController::class)->name('accounting.accounts.export');
        Route::get('/leases/{lease}/statement/export', ExportLeaseStatementController::class)->whereUuid('lease')->name('accounting.leases.statement-export');
    });

    Route::middleware('throttle:120,1,accounting-lines')->group(function (): void {
        Route::get('/lines', ListJournalLinesController::class)->name('accounting.lines.index');
        Route::get('/ledger/summary', ShowLedgerSummaryController::class)->name('accounting.ledger.summary');
        Route::get('/accounts/{account}/parties', ListSubAccountsController::class)->whereUuid('account')->name('accounting.accounts.parties');
        Route::get('/leases/{lease}/movements', ListLeaseMovementsController::class)->whereUuid('lease')->name('accounting.leases.movements');
    });
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,manager,accountant', 'throttle:120,1,accounting-periodes'])->prefix('org/{organization}/accounting')->group(function (): void {
    Route::get('/periods', ListPeriodsController::class)->name('accounting.periods.index');
});
