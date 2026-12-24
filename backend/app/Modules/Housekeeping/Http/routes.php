<?php

declare(strict_types=1);

use App\Modules\Housekeeping\Http\Controllers\Organization\AssignTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\AutoAssignTasksController;
use App\Modules\Housekeeping\Http\Controllers\Organization\CancelTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\CompleteTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\CreateTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\InspectTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ListRoomsController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ListTasksController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ReopenTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\SetRoomConditionController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ShowStatsController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ShowTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\StartTaskController;
use App\Modules\Housekeeping\Http\Controllers\Organization\ToggleChecklistItemController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:organization'])->prefix('org/{organization}/housekeeping')->group(function (): void {
    Route::middleware(['organization', 'throttle:120,1,housekeeping-read'])->group(function (): void {
        Route::get('/tasks', ListTasksController::class)->name('housekeeping.tasks.index');
        Route::get('/tasks/{task}', ShowTaskController::class)->whereUuid('task')->name('housekeeping.tasks.show');
        Route::get('/rooms', ListRoomsController::class)->name('housekeeping.rooms.index');
        Route::get('/stats', ShowStatsController::class)->name('housekeeping.stats.show');
    });

    Route::middleware(['organization:owner,admin,manager', 'throttle:60,1,housekeeping-write'])->group(function (): void {
        Route::post('/tasks', CreateTaskController::class)->name('housekeeping.tasks.store');
        Route::post('/tasks/auto-assign', AutoAssignTasksController::class)->middleware('throttle:10,1,housekeeping-auto-assign')->name('housekeeping.tasks.auto-assign');
        Route::post('/tasks/{task}/start', StartTaskController::class)->whereUuid('task')->name('housekeeping.tasks.start');
        Route::post('/tasks/{task}/complete', CompleteTaskController::class)->whereUuid('task')->name('housekeeping.tasks.complete');
        Route::post('/tasks/{task}/inspect', InspectTaskController::class)->whereUuid('task')->name('housekeeping.tasks.inspect');
        Route::post('/tasks/{task}/reopen', ReopenTaskController::class)->whereUuid('task')->name('housekeeping.tasks.reopen');
        Route::post('/tasks/{task}/cancel', CancelTaskController::class)->whereUuid('task')->name('housekeeping.tasks.cancel');
        Route::post('/tasks/{task}/assign', AssignTaskController::class)->whereUuid('task')->name('housekeeping.tasks.assign');
        Route::patch('/tasks/{task}/items/{item}', ToggleChecklistItemController::class)->whereUuid(['task', 'item'])->name('housekeeping.tasks.items.update');
        Route::put('/rooms/{unit}/condition', SetRoomConditionController::class)->whereUuid('unit')->name('housekeeping.rooms.condition');
    });
});
