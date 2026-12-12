<?php

declare(strict_types=1);

use App\Modules\Accounting\Http\Controllers\Organization\DestroyLedgerMatchController;
use App\Modules\Accounting\Http\Controllers\Organization\ListAccountsController;
use App\Modules\Accounting\Http\Controllers\Organization\ListEntriesController;
use App\Modules\Accounting\Http\Controllers\Organization\ListPeriodsController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowAccountLedgerController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowEntryController;
use App\Modules\Accounting\Http\Controllers\Organization\ShowLeaseStatementController;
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
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,manager,accountant', 'throttle:120,1,accounting-periodes'])->prefix('org/{organization}/accounting')->group(function (): void {
    Route::get('/periods', ListPeriodsController::class)->name('accounting.periods.index');
});
