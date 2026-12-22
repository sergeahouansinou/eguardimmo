<?php

declare(strict_types=1);

use App\Modules\Inventory\Http\Controllers\Organization\CreateItemController;
use App\Modules\Inventory\Http\Controllers\Organization\ListItemMovementsController;
use App\Modules\Inventory\Http\Controllers\Organization\ListItemsController;
use App\Modules\Inventory\Http\Controllers\Organization\ListMovementsController;
use App\Modules\Inventory\Http\Controllers\Organization\RecordMovementController;
use App\Modules\Inventory\Http\Controllers\Organization\ShowItemController;
use App\Modules\Inventory\Http\Controllers\Organization\ShowStatsController;
use App\Modules\Inventory\Http\Controllers\Organization\UpdateItemController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:organization'])->prefix('org/{organization}/inventory')->group(function (): void {
    Route::middleware(['organization', 'throttle:120,1,inventory-read'])->group(function (): void {
        Route::get('/items', ListItemsController::class)->name('inventory.items.index');
        Route::get('/items/{item}', ShowItemController::class)->whereUuid('item')->name('inventory.items.show');
        Route::get('/items/{item}/movements', ListItemMovementsController::class)->whereUuid('item')->name('inventory.items.movements');
        Route::get('/movements', ListMovementsController::class)->name('inventory.movements.index');
        Route::get('/stats', ShowStatsController::class)->name('inventory.stats');
    });

    Route::middleware(['organization:owner,admin,manager', 'throttle:60,1,inventory-write'])->group(function (): void {
        Route::post('/items', CreateItemController::class)->name('inventory.items.store');
        Route::patch('/items/{item}', UpdateItemController::class)->whereUuid('item')->name('inventory.items.update');
        Route::post('/movements', RecordMovementController::class)->name('inventory.movements.store');
    });
});
