<?php

declare(strict_types=1);

use App\Modules\Identity\Http\Controllers\HandleProviderCallbackController;
use App\Modules\Identity\Http\Controllers\LinkProviderController;
use App\Modules\Identity\Http\Controllers\ReauthenticateWithTwoFactorController;
use App\Modules\Identity\Http\Controllers\RedirectToProviderController;
use App\Modules\Identity\Http\Controllers\RegisterController;
use App\Modules\Identity\Http\Controllers\RequestWebEmailCodeController;
use App\Modules\Identity\Http\Controllers\VerifyWebEmailCodeController;
use App\Modules\Identity\Http\Middleware\EnsurePendingLoginValid;
use Illuminate\Support\Facades\Route;

Route::middleware('throttle:auth')->group(function (): void {
    Route::post('/register', RegisterController::class)->middleware('guest:web')->name('identity.register');

    Route::middleware(['guest:web', EnsurePendingLoginValid::class])->prefix('/two-factor-challenge/email')->group(function (): void {
        Route::post('/', RequestWebEmailCodeController::class)->name('identity.two-factor-challenge.email');
        Route::post('/verify', VerifyWebEmailCodeController::class)->name('identity.two-factor-challenge.email.verify');
    });

    Route::post('/reauthenticate/two-factor', ReauthenticateWithTwoFactorController::class)
        ->middleware('auth:web')
        ->name('identity.reauthenticate.two-factor');

    Route::prefix('/social/{provider}')->whereIn('provider', ['google', 'apple'])->group(function (): void {
        Route::get('/redirect', RedirectToProviderController::class)->name('identity.social.redirect');
        Route::post('/link', LinkProviderController::class)
            ->middleware(['auth:web', 'verified', 'reauthenticated'])
            ->name('identity.social.link');
        Route::match(['get', 'post'], '/callback', HandleProviderCallbackController::class)->name('identity.social.callback');
    });
});
