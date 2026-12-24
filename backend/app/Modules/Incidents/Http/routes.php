<?php

declare(strict_types=1);

use App\Modules\Incidents\Http\Controllers\Organization\ChangeIncidentStatusController;
use App\Modules\Incidents\Http\Controllers\Organization\CreateCorrectiveTaskController;
use App\Modules\Incidents\Http\Controllers\Organization\CreateIncidentController;
use App\Modules\Incidents\Http\Controllers\Organization\DeleteIncidentController;
use App\Modules\Incidents\Http\Controllers\Organization\ListIncidentsController;
use App\Modules\Incidents\Http\Controllers\Organization\ListInspectionElementsController;
use App\Modules\Incidents\Http\Controllers\Organization\ShowIncidentController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:organization', 'no-operator-token'])->prefix('org/{organization}/incidents')->group(function (): void {
    Route::middleware(['organization', 'entitled:maintenance', 'throttle:120,1,incidents-lecture'])->group(function (): void {
        Route::get('/', ListIncidentsController::class)->name('incidents.index');
        Route::get('/elements', ListInspectionElementsController::class)->name('incidents.elements');
        Route::get('/{incident}', ShowIncidentController::class)->whereUuid('incident')->name('incidents.show');
    });

    Route::middleware(['organization:owner,admin,manager', 'entitled:maintenance', 'throttle:60,1,incidents-ecriture'])->group(function (): void {
        Route::post('/', CreateIncidentController::class)->name('incidents.store');
        Route::patch('/{incident}/status', ChangeIncidentStatusController::class)->whereUuid('incident')->name('incidents.status');
        Route::delete('/{incident}', DeleteIncidentController::class)->whereUuid('incident')->name('incidents.destroy');
        Route::post('/{incident}/tasks', CreateCorrectiveTaskController::class)->whereUuid('incident')->name('incidents.tasks.store');
    });
});
