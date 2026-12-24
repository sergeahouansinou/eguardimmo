<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\SettingsSection;
use App\Modules\Organizations\Http\Controllers\AcceptInvitationController;
use App\Modules\Organizations\Http\Controllers\Account\AcceptOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Account\ListOwnershipTransfersController;
use App\Modules\Organizations\Http\Controllers\Account\RefuseOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Account\ShowOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Console\ListConsoleOrganizationsController;
use App\Modules\Organizations\Http\Controllers\Console\ShowConsoleOrganizationController;
use App\Modules\Organizations\Http\Controllers\CreateOrganizationController;
use App\Modules\Organizations\Http\Controllers\Organization\CancelOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Organization\DeactivateMemberController;
use App\Modules\Organizations\Http\Controllers\Organization\DestroySavedViewController;
use App\Modules\Organizations\Http\Controllers\Organization\ExportActivityController;
use App\Modules\Organizations\Http\Controllers\Organization\InitiateOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Organization\InviteMemberController;
use App\Modules\Organizations\Http\Controllers\Organization\ListActivityController;
use App\Modules\Organizations\Http\Controllers\Organization\ListMembersController;
use App\Modules\Organizations\Http\Controllers\Organization\ListRolesController;
use App\Modules\Organizations\Http\Controllers\Organization\ListSavedViewsController;
use App\Modules\Organizations\Http\Controllers\Organization\ListSettingsController;
use App\Modules\Organizations\Http\Controllers\Organization\ReactivateMemberController;
use App\Modules\Organizations\Http\Controllers\Organization\RemoveLogoController;
use App\Modules\Organizations\Http\Controllers\Organization\RemoveMemberController;
use App\Modules\Organizations\Http\Controllers\Organization\ResendInvitationController;
use App\Modules\Organizations\Http\Controllers\Organization\ResetAllSettingsController;
use App\Modules\Organizations\Http\Controllers\Organization\ResetSettingsController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowActivityController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowLegalIdentityController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowLogoController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowOrganizationController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowOrganizationOwnershipTransferController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowPublicProfileController;
use App\Modules\Organizations\Http\Controllers\Organization\ShowSettingsController;
use App\Modules\Organizations\Http\Controllers\Organization\StoreSavedViewController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateLegalIdentityController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateMemberController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateMemberProfileController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateOrganizationController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdatePublicProfileController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateSavedViewController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateSecurityController;
use App\Modules\Organizations\Http\Controllers\Organization\UpdateSettingsController;
use App\Modules\Organizations\Http\Controllers\Organization\UploadLogoController;
use App\Modules\Organizations\Http\Controllers\ResubmitOrganizationApplicationController;
use App\Modules\Organizations\Http\Controllers\ShowCurrentOrganizationApplicationController;
use App\Modules\Organizations\Http\Controllers\StoreOrganizationApplicationController;
use Illuminate\Support\Facades\Route;

$sectionsDeReglages = array_map(fn (SettingsSection $s): string => $s->value, SettingsSection::cases());

Route::middleware(['auth:sanctum', 'no-operator-token', 'verified'])->group(function (): void {
    Route::post('/organizations', CreateOrganizationController::class)->middleware('throttle:6,1')->name('organizations.store');
    Route::get('/organization-applications/current', ShowCurrentOrganizationApplicationController::class)->middleware('throttle:60,1,org-application-read')->name('organizations.applications.current');
    Route::post('/organization-applications', StoreOrganizationApplicationController::class)->middleware('throttle:5,60,org-application-write')->name('organizations.applications.store');
    Route::post('/organization-applications/{application}/resubmission', ResubmitOrganizationApplicationController::class)->whereUuid('application')->middleware('throttle:10,60,org-application-resubmit')->name('organizations.applications.resubmit');
    Route::post('/invitations/acceptance', AcceptInvitationController::class)->middleware('throttle:auth')->name('organizations.invitations.accept');
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization'])->prefix('org/{organization}')->group(function () use ($sectionsDeReglages): void {
    Route::get('/', ShowOrganizationController::class)->name('organizations.show');
    Route::get('/members', ListMembersController::class)->name('organizations.members.index');
    Route::patch('/profile', UpdateMemberProfileController::class)->middleware('throttle:20,1,org-profile')->name('organizations.profile.update');
    Route::get('/roles', ListRolesController::class)->middleware('throttle:60,1,org-roles')->name('organizations.roles.index');
    Route::get('/legal-identity', ShowLegalIdentityController::class)->name('organizations.legal-identity.show');
    Route::get('/public-profile', ShowPublicProfileController::class)->middleware('throttle:60,1,org-public-profile')->name('organizations.public-profile.show');
    Route::get('/logo', ShowLogoController::class)->middleware('throttle:120,1,org-logo')->name('organizations.logo.show');
    Route::get('/saved-views', ListSavedViewsController::class)->middleware('throttle:120,1,org-saved-views')->name('organizations.saved-views.index');
    Route::post('/saved-views', StoreSavedViewController::class)->middleware('throttle:30,1,org-saved-views-write')->name('organizations.saved-views.store');
    Route::patch('/saved-views/{savedView}', UpdateSavedViewController::class)->whereUuid('savedView')->middleware('throttle:30,1,org-saved-views-write')->name('organizations.saved-views.update');
    Route::delete('/saved-views/{savedView}', DestroySavedViewController::class)->whereUuid('savedView')->middleware('throttle:30,1,org-saved-views-write')->name('organizations.saved-views.destroy');
    Route::get('/settings', ListSettingsController::class)->middleware('throttle:120,1,org-settings')->name('organizations.settings.index');
    Route::get('/settings/{section}', ShowSettingsController::class)->whereIn('section', $sectionsDeReglages)->middleware('throttle:120,1,org-settings')->name('organizations.settings.show');
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin'])->prefix('org/{organization}')->group(function () use ($sectionsDeReglages): void {
    Route::post('/members', InviteMemberController::class)->name('organizations.members.store');
    Route::patch('/members/{member}', UpdateMemberController::class)->whereUuid('member')->name('organizations.members.update');
    Route::delete('/members/{member}', RemoveMemberController::class)->whereUuid('member')->name('organizations.members.destroy');
    Route::post('/members/{member}/invitation', ResendInvitationController::class)->whereUuid('member')->name('organizations.members.invitation.resend');
    Route::post('/members/{member}/deactivation', DeactivateMemberController::class)->whereUuid('member')->name('organizations.members.deactivate');
    Route::delete('/members/{member}/deactivation', ReactivateMemberController::class)->whereUuid('member')->name('organizations.members.reactivate');
    Route::patch('/', UpdateOrganizationController::class)->middleware('throttle:30,1,org-update')->name('organizations.update');
    Route::put('/security', UpdateSecurityController::class)->name('organizations.security.update');
    Route::put('/legal-identity', UpdateLegalIdentityController::class)->middleware('throttle:30,1')->name('organizations.legal-identity.update');
    Route::put('/public-profile', UpdatePublicProfileController::class)->middleware('throttle:20,1,org-public-profile-write')->name('organizations.public-profile.update');
    Route::post('/logo', UploadLogoController::class)->middleware('throttle:10,1,org-logo-write')->name('organizations.logo.store');
    Route::delete('/logo', RemoveLogoController::class)->middleware('throttle:10,1,org-logo-write')->name('organizations.logo.destroy');
    Route::put('/settings/{section}', UpdateSettingsController::class)->whereIn('section', $sectionsDeReglages)->middleware('throttle:30,1,org-settings-write')->name('organizations.settings.update');
    Route::delete('/settings/{section}', ResetSettingsController::class)->whereIn('section', $sectionsDeReglages)->middleware('throttle:30,1,org-settings-write')->name('organizations.settings.reset');
    Route::delete('/settings', ResetAllSettingsController::class)->middleware('throttle:30,1,org-settings-write')->name('organizations.settings.reset-all');
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,manager', 'throttle:60,1,org-activity'])->prefix('org/{organization}')->group(function (): void {
    Route::get('/activity', ListActivityController::class)->name('organizations.activity.index');
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin', 'two-factor', 'reauthenticated', 'throttle:5,60,org-activity-export'])->prefix('org/{organization}')->group(function (): void {
    Route::get('/activity/export', ExportActivityController::class)->name('organizations.activity.export');
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin', 'throttle:60,1,org-activity'])->prefix('org/{organization}')->group(function (): void {
    Route::get('/activity/{activity}', ShowActivityController::class)->whereUuid('activity')->name('organizations.activity.show');
});

Route::middleware(['auth:sanctum', 'space:operator', 'operator:admin,support,compliance,billing', 'throttle:console-read'])->prefix('console/organizations')->group(function (): void {
    Route::get('/', ListConsoleOrganizationsController::class)->name('organizations.console.index');
    Route::get('/{organization}', ShowConsoleOrganizationController::class)->whereUuid('organization')->name('organizations.console.show');
});

Route::middleware(['auth:sanctum', 'no-operator-token', 'verified'])->prefix('me/ownership-transfers')->group(function (): void {
    Route::get('/', ListOwnershipTransfersController::class)->middleware('throttle:60,1,ownership-transfer-read')->name('organizations.ownership-transfers.index');
    Route::get('/{transfer}', ShowOwnershipTransferController::class)->whereUuid('transfer')->middleware('throttle:60,1,ownership-transfer-read')->name('organizations.ownership-transfers.show');
    Route::post('/{transfer}/acceptance', AcceptOwnershipTransferController::class)->whereUuid('transfer')->middleware('throttle:5,1,ownership-transfer-accept')->name('organizations.ownership-transfers.accept');
    Route::post('/{transfer}/refusal', RefuseOwnershipTransferController::class)->whereUuid('transfer')->middleware('throttle:10,1,ownership-transfer-refuse')->name('organizations.ownership-transfers.refuse');
});

Route::middleware(['auth:sanctum', 'space:organization', 'verified', 'organization:owner'])->prefix('org/{organization}/ownership-transfer')->group(function (): void {
    Route::get('/', ShowOrganizationOwnershipTransferController::class)->middleware('throttle:60,1,org-ownership-transfer-read')->name('organizations.ownership-transfer.show');
    Route::delete('/', CancelOwnershipTransferController::class)->middleware('throttle:10,1,org-ownership-transfer-write')->name('organizations.ownership-transfer.cancel');
});

Route::middleware(['auth:sanctum', 'space:organization', 'verified', 'organization:owner', 'two-factor', 'reauthenticated:two-factor', 'throttle:5,60,org-ownership-transfer-initiate'])->prefix('org/{organization}/ownership-transfer')->group(function (): void {
    Route::post('/', InitiateOwnershipTransferController::class)->name('organizations.ownership-transfer.store');
});
