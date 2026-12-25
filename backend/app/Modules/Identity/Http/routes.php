<?php

declare(strict_types=1);

use App\Modules\Identity\Http\Controllers\CancelEmailChangeController;
use App\Modules\Identity\Http\Controllers\CompleteMobileTwoFactorController;
use App\Modules\Identity\Http\Controllers\ConfirmEmailChangeController;
use App\Modules\Identity\Http\Controllers\ConfirmMobilePasswordResetController;
use App\Modules\Identity\Http\Controllers\ConfirmTwoFactorSetupController;
use App\Modules\Identity\Http\Controllers\Console\ListActivityController;
use App\Modules\Identity\Http\Controllers\Console\ListOperatorsController;
use App\Modules\Identity\Http\Controllers\Console\ReviewAccountSuspensionController;
use App\Modules\Identity\Http\Controllers\Console\RevokeAccountSessionsController;
use App\Modules\Identity\Http\Controllers\Console\SearchAccountsController;
use App\Modules\Identity\Http\Controllers\Console\ShowAccountController;
use App\Modules\Identity\Http\Controllers\Console\ShowActivityController;
use App\Modules\Identity\Http\Controllers\Console\SuspendAccountController;
use App\Modules\Identity\Http\Controllers\DeleteAccountController;
use App\Modules\Identity\Http\Controllers\DisableTwoFactorController;
use App\Modules\Identity\Http\Controllers\IssueConsoleTokenController;
use App\Modules\Identity\Http\Controllers\IssueMobileTokenController;
use App\Modules\Identity\Http\Controllers\IssueSocialMobileTokenController;
use App\Modules\Identity\Http\Controllers\ListDevicesController;
use App\Modules\Identity\Http\Controllers\ListProfilesController;
use App\Modules\Identity\Http\Controllers\ReauthenticateTokenController;
use App\Modules\Identity\Http\Controllers\RegenerateRecoveryCodesController;
use App\Modules\Identity\Http\Controllers\RegisterMobileController;
use App\Modules\Identity\Http\Controllers\RemoveAvatarController;
use App\Modules\Identity\Http\Controllers\RequestConsoleEmailCodeController;
use App\Modules\Identity\Http\Controllers\RequestEmailChangeController;
use App\Modules\Identity\Http\Controllers\RequestMobileEmailCodeController;
use App\Modules\Identity\Http\Controllers\RequestMobilePasswordResetController;
use App\Modules\Identity\Http\Controllers\ResendEmailVerificationController;
use App\Modules\Identity\Http\Controllers\RevokeCurrentTokenController;
use App\Modules\Identity\Http\Controllers\RevokeDeviceController;
use App\Modules\Identity\Http\Controllers\RevokeOtherDevicesController;
use App\Modules\Identity\Http\Controllers\ShowAvatarController;
use App\Modules\Identity\Http\Controllers\ShowConsoleMeController;
use App\Modules\Identity\Http\Controllers\ShowMeController;
use App\Modules\Identity\Http\Controllers\ShowPasswordResetStatusController;
use App\Modules\Identity\Http\Controllers\ShowSecurityController;
use App\Modules\Identity\Http\Controllers\ShowSignInActivityController;
use App\Modules\Identity\Http\Controllers\StartTwoFactorSetupController;
use App\Modules\Identity\Http\Controllers\UpdateMeController;
use App\Modules\Identity\Http\Controllers\UpdatePasswordController;
use App\Modules\Identity\Http\Controllers\UpdatePhoneController;
use App\Modules\Identity\Http\Controllers\UploadAvatarController;
use App\Modules\Identity\Http\Controllers\VerifyEmailFromLinkController;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'no-operator-token'])->group(function (): void {
    Route::get('/me', ShowMeController::class)->name('identity.me');
    Route::delete('/me', DeleteAccountController::class)->middleware('throttle:reauth')->name('identity.me.destroy');
    Route::patch('/me', UpdateMeController::class)->middleware('throttle:10,1,profile-update')->name('identity.me.update');
    Route::put('/me/phone', UpdatePhoneController::class)->middleware(['reauthenticated', 'throttle:10,60,phone-update'])->name('identity.phone.update');
    Route::post('/me/email-change', RequestEmailChangeController::class)->middleware(['reauthenticated', 'throttle:3,60,email-change'])->name('identity.email-change.store');
    Route::delete('/me/email-change', CancelEmailChangeController::class)->middleware('throttle:10,60,email-change-cancel')->name('identity.email-change.destroy');
    Route::post('/me/email-change/confirmation', ConfirmEmailChangeController::class)->middleware('throttle:auth')->name('identity.email-change.confirm');
    Route::put('/me/password', UpdatePasswordController::class)->middleware(['throttle:5,1,password-update', 'reauthenticated'])->name('identity.password.update');
    Route::post('/me/two-factor', StartTwoFactorSetupController::class)->middleware(['throttle:5,1,two-factor-setup', 'reauthenticated'])->name('identity.two-factor.store');
    Route::post('/me/two-factor/confirmation', ConfirmTwoFactorSetupController::class)->middleware('throttle:5,1,two-factor-confirm')->name('identity.two-factor.confirm');
    Route::delete('/me/two-factor', DisableTwoFactorController::class)->middleware(['throttle:5,1,two-factor-disable', 'two-factor', 'reauthenticated:two-factor'])->name('identity.two-factor.destroy');
    Route::post('/me/two-factor/recovery-codes', RegenerateRecoveryCodesController::class)->middleware(['throttle:5,1,two-factor-recovery', 'two-factor', 'reauthenticated:two-factor'])->name('identity.two-factor.recovery-codes');
    Route::get('/me/avatar', ShowAvatarController::class)->middleware('throttle:120,1,avatar-read')->name('identity.avatar.show');
    Route::post('/me/avatar', UploadAvatarController::class)->middleware('throttle:10,1,avatar-write')->name('identity.avatar.store');
    Route::delete('/me/avatar', RemoveAvatarController::class)->middleware('throttle:10,1,avatar-write')->name('identity.avatar.destroy');
    Route::delete('/me/devices', RevokeOtherDevicesController::class)->middleware(['throttle:5,1,devices-revoke-others', 'reauthenticated'])->name('identity.devices.destroy-others');
    Route::get('/me/security', ShowSecurityController::class)->name('identity.security');
    Route::get('/me/sign-in-activity', ShowSignInActivityController::class)->middleware('throttle:30,1,sign-in-activity')->name('identity.sign-in-activity');
    Route::get('/me/profiles', ListProfilesController::class)->name('identity.profiles');
    Route::get('/me/devices', ListDevicesController::class)->name('identity.devices.index');
    Route::delete('/me/devices/{device}', RevokeDeviceController::class)->whereUuid('device')->name('identity.devices.destroy');
    Route::delete('/auth/token', RevokeCurrentTokenController::class)->name('identity.token.destroy');
    Route::post('/auth/reauthentication', ReauthenticateTokenController::class)->middleware('throttle:reauth')->name('identity.token.reauthenticate');
});

Route::middleware('throttle:auth')->group(function (): void {
    Route::post('/auth/email/verify/{id}/{hash}', VerifyEmailFromLinkController::class)->name('identity.email.verify');
    Route::post('/auth/email/verification-notification', ResendEmailVerificationController::class)
        ->middleware('throttle:verification-resend')
        ->name('identity.email.resend');
    Route::post('/auth/password-reset/status', ShowPasswordResetStatusController::class)->name('identity.password-reset.status');
    Route::post('/auth/mobile/register', RegisterMobileController::class)
        ->middleware('throttle:mobile-register')
        ->name('identity.mobile.register');
    Route::post('/auth/mobile/password-reset', RequestMobilePasswordResetController::class)
        ->middleware('throttle:mobile-password-reset')
        ->name('identity.mobile.password-reset.store');
    Route::post('/auth/mobile/password-reset/confirm', ConfirmMobilePasswordResetController::class)
        ->middleware('throttle:mobile-password-reset-confirm')
        ->name('identity.mobile.password-reset.confirm');
    Route::post('/auth/token', IssueMobileTokenController::class)->name('identity.token.store');
    Route::post('/auth/token/two-factor', CompleteMobileTwoFactorController::class)->name('identity.token.two-factor');
    Route::post('/auth/token/two-factor/email', RequestMobileEmailCodeController::class)->name('identity.token.two-factor.email');
    Route::post('/auth/social/{provider}/token', IssueSocialMobileTokenController::class)
        ->whereIn('provider', ['google', 'apple'])
        ->name('identity.social.token');
    Route::post('/console/auth/token', IssueConsoleTokenController::class)->name('identity.console.token.store');
    Route::post('/console/auth/email-code', RequestConsoleEmailCodeController::class)->name('identity.console.email-code.store');
});

Route::middleware(['auth:sanctum', 'space:operator'])->prefix('console')->group(function (): void {
    Route::middleware(['operator:any', 'throttle:console-read'])->group(function (): void {
        Route::get('/me', ShowConsoleMeController::class)->name('identity.console.me');
    });
    Route::delete('/auth/token', RevokeCurrentTokenController::class)->middleware('operator:any')->name('identity.console.token.destroy');
    Route::middleware(['operator:admin,support,compliance', 'throttle:console-read'])->group(function (): void {
        Route::get('/activity', ListActivityController::class)->name('identity.console.activity.index');
        Route::get('/activity/{activity}', ShowActivityController::class)->whereUuid('activity')->name('identity.console.activity.show');
    });
    Route::get('/accounts', SearchAccountsController::class)->middleware(['operator:admin,support,compliance', 'throttle:console-account-search'])->name('identity.console.accounts.search');
    Route::get('/accounts/{user}', ShowAccountController::class)->whereUuid('user')->middleware(['operator:admin,support,compliance', 'throttle:console-read'])->name('identity.console.accounts.show');
    Route::middleware(['operator:admin,support', 'throttle:console-write', 'operator-proof'])->group(function (): void {
        Route::post('/accounts/{user}/session-revocation', RevokeAccountSessionsController::class)->whereUuid('user')->name('identity.console.accounts.session_revocation');
        Route::post('/accounts/{user}/suspension', SuspendAccountController::class)->whereUuid('user')->name('identity.console.accounts.suspension');
    });
    Route::post('/accounts/{user}/suspension/review', ReviewAccountSuspensionController::class)->whereUuid('user')->middleware(['operator:admin,compliance', 'throttle:console-write', 'operator-proof'])->name('identity.console.accounts.suspension_review');
    Route::get('/operators', ListOperatorsController::class)->middleware(['operator:admin', 'throttle:console-read'])->name('identity.console.operators.index');
});
