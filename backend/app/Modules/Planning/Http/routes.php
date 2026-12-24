<?php

declare(strict_types=1);

use App\Modules\Planning\Http\Controllers\Organization\ApproveUnavailabilityController;
use App\Modules\Planning\Http\Controllers\Organization\ArchiveServiceController;
use App\Modules\Planning\Http\Controllers\Organization\BulkAssignTasksController;
use App\Modules\Planning\Http\Controllers\Organization\BulkCompleteTasksController;
use App\Modules\Planning\Http\Controllers\Organization\BulkPostponeTasksController;
use App\Modules\Planning\Http\Controllers\Organization\CancelEventController;
use App\Modules\Planning\Http\Controllers\Organization\CancelTaskController;
use App\Modules\Planning\Http\Controllers\Organization\CompleteTaskController;
use App\Modules\Planning\Http\Controllers\Organization\CreateAssignmentController;
use App\Modules\Planning\Http\Controllers\Organization\CreateEventController;
use App\Modules\Planning\Http\Controllers\Organization\CreateServiceController;
use App\Modules\Planning\Http\Controllers\Organization\CreateTaskController;
use App\Modules\Planning\Http\Controllers\Organization\CreateUnavailabilityController;
use App\Modules\Planning\Http\Controllers\Organization\DeleteAssignmentController;
use App\Modules\Planning\Http\Controllers\Organization\DeleteServiceController;
use App\Modules\Planning\Http\Controllers\Organization\DeleteUnavailabilityController;
use App\Modules\Planning\Http\Controllers\Organization\ListAssignmentsController;
use App\Modules\Planning\Http\Controllers\Organization\ListEventsController;
use App\Modules\Planning\Http\Controllers\Organization\ListServicesController;
use App\Modules\Planning\Http\Controllers\Organization\ListTasksController;
use App\Modules\Planning\Http\Controllers\Organization\ListUnavailabilitiesController;
use App\Modules\Planning\Http\Controllers\Organization\PublishServiceController;
use App\Modules\Planning\Http\Controllers\Organization\ReopenTaskController;
use App\Modules\Planning\Http\Controllers\Organization\ShowAssignmentController;
use App\Modules\Planning\Http\Controllers\Organization\ShowEventController;
use App\Modules\Planning\Http\Controllers\Organization\ShowServiceController;
use App\Modules\Planning\Http\Controllers\Organization\ShowTaskController;
use App\Modules\Planning\Http\Controllers\Organization\ShowTeamStatsController;
use App\Modules\Planning\Http\Controllers\Organization\ShowUnavailabilityController;
use App\Modules\Planning\Http\Controllers\Organization\UpdateEventController;
use App\Modules\Planning\Http\Controllers\Organization\UpdateTaskController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:organization'])->prefix('org/{organization}/planning')->group(function (): void {
    Route::middleware(['organization', 'throttle:120,1,planning-read'])->group(function (): void {
        Route::get('/events', ListEventsController::class)->name('planning.events.index');
        Route::get('/events/{event}', ShowEventController::class)->whereUuid('event')->name('planning.events.show');
        Route::get('/tasks', ListTasksController::class)->name('planning.tasks.index');
        Route::get('/tasks/{task}', ShowTaskController::class)->whereUuid('task')->name('planning.tasks.show');

        Route::get('/services', ListServicesController::class)->name('planning.services.index');
        Route::get('/services/{service}', ShowServiceController::class)->whereUuid('service')->name('planning.services.show');
        Route::get('/assignments', ListAssignmentsController::class)->name('planning.assignments.index');
        Route::get('/assignments/{assignment}', ShowAssignmentController::class)->whereUuid('assignment')->name('planning.assignments.show');
        Route::get('/unavailabilities', ListUnavailabilitiesController::class)->name('planning.unavailabilities.index');
        Route::get('/unavailabilities/{unavailability}', ShowUnavailabilityController::class)->whereUuid('unavailability')->name('planning.unavailabilities.show');
        Route::get('/team/stats', ShowTeamStatsController::class)->name('planning.team.stats');
    });

    Route::middleware(['organization:owner,admin,manager', 'throttle:60,1,planning-write'])->group(function (): void {
        Route::post('/events', CreateEventController::class)->name('planning.events.store');
        Route::patch('/events/{event}', UpdateEventController::class)->whereUuid('event')->name('planning.events.update');
        Route::post('/events/{event}/cancel', CancelEventController::class)->whereUuid('event')->name('planning.events.cancel');

        Route::post('/tasks', CreateTaskController::class)->name('planning.tasks.store');
        Route::patch('/tasks/{task}', UpdateTaskController::class)->whereUuid('task')->name('planning.tasks.update');
        Route::post('/tasks/{task}/cancel', CancelTaskController::class)->whereUuid('task')->name('planning.tasks.cancel');

        Route::post('/tasks/bulk/complete', BulkCompleteTasksController::class)->name('planning.tasks.bulk.complete');
        Route::post('/tasks/bulk/postpone', BulkPostponeTasksController::class)->name('planning.tasks.bulk.postpone');
        Route::post('/tasks/bulk/assign', BulkAssignTasksController::class)->name('planning.tasks.bulk.assign');

        Route::post('/services', CreateServiceController::class)->name('planning.services.store');
        Route::post('/services/{service}/publish', PublishServiceController::class)->whereUuid('service')->name('planning.services.publish');
        Route::post('/services/{service}/archive', ArchiveServiceController::class)->whereUuid('service')->name('planning.services.archive');
        Route::delete('/services/{service}', DeleteServiceController::class)->whereUuid('service')->name('planning.services.destroy');
        Route::post('/assignments', CreateAssignmentController::class)->name('planning.assignments.store');
        Route::delete('/assignments/{assignment}', DeleteAssignmentController::class)->whereUuid('assignment')->name('planning.assignments.destroy');
        Route::post('/unavailabilities', CreateUnavailabilityController::class)->name('planning.unavailabilities.store');
        Route::post('/unavailabilities/{unavailability}/approve', ApproveUnavailabilityController::class)->whereUuid('unavailability')->name('planning.unavailabilities.approve');
        Route::delete('/unavailabilities/{unavailability}', DeleteUnavailabilityController::class)->whereUuid('unavailability')->name('planning.unavailabilities.destroy');
    });

    Route::middleware(['organization', 'throttle:60,1,planning-write'])->group(function (): void {
        Route::post('/tasks/{task}/complete', CompleteTaskController::class)->whereUuid('task')->name('planning.tasks.complete');
        Route::post('/tasks/{task}/reopen', ReopenTaskController::class)->whereUuid('task')->name('planning.tasks.reopen');
    });
});
