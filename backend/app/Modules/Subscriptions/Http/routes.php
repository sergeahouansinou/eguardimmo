<?php

declare(strict_types=1);

use App\Modules\Subscriptions\Http\Controllers\BillingWebhookController;
use App\Modules\Subscriptions\Http\Controllers\Console\CreatePlanVersionController;
use App\Modules\Subscriptions\Http\Controllers\Console\ListPlansController;
use App\Modules\Subscriptions\Http\Controllers\Console\ListSubscriptionsController;
use App\Modules\Subscriptions\Http\Controllers\Console\ShowOrganizationEntitlementsController;
use App\Modules\Subscriptions\Http\Controllers\Console\ShowPlanController;
use App\Modules\Subscriptions\Http\Controllers\Console\UpdatePlanVersionController;
use App\Modules\Subscriptions\Http\Controllers\Organization\CancelSubscriptionController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ChangeSubscriptionPlanController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ListBillingInvoicesController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ListBillingPlansController;
use App\Modules\Subscriptions\Http\Controllers\Organization\OpenBillingPortalController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ResumeSubscriptionController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ShowSubscriptionController;
use App\Modules\Subscriptions\Http\Controllers\Organization\ShowSubscriptionUsageController;
use App\Modules\Subscriptions\Http\Controllers\Organization\StartHostedSubscriptionCheckoutController;
use App\Modules\Subscriptions\Http\Controllers\Organization\StartSubscriptionCheckoutController;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;

Route::middleware(['auth:sanctum', 'space:operator'])->prefix('console')->group(function (): void {
    Route::middleware(['operator:admin,billing', 'throttle:console-read'])->group(function (): void {
        Route::get('/plans', ListPlansController::class)->name('subscriptions.console.plans.index');
        Route::get('/plans/{plan}', ShowPlanController::class)->where('plan', '[A-Za-z0-9_-]{1,64}')->name('subscriptions.console.plans.show');
        Route::get('/subscriptions', ListSubscriptionsController::class)->name('subscriptions.console.subscriptions.index');
    });
    Route::get('/organizations/{organization}/entitlements', ShowOrganizationEntitlementsController::class)->whereUuid('organization')
        ->middleware(['operator:admin,support,compliance,billing', 'throttle:console-read'])->name('subscriptions.console.entitlements.show');
    Route::middleware(['operator:billing', 'throttle:console-write', 'operator-proof'])->group(function (): void {
        Route::post('/plans/{plan}/versions', CreatePlanVersionController::class)->where('plan', '[A-Za-z0-9_-]{1,64}')->name('subscriptions.console.versions.store');
        Route::patch('/plan-versions/{version}', UpdatePlanVersionController::class)->whereUuid('version')->name('subscriptions.console.versions.update');
    });
});

Route::get('/org/{organization}/subscription', ShowSubscriptionController::class)->whereUuid('organization')
    ->middleware(['auth:sanctum', 'space:organization', 'organization', 'throttle:120,1,org-subscription'])->name('subscriptions.organization.show');

Route::post('/webhooks/billing/{provider}', BillingWebhookController::class)->where('provider', '[a-z0-9_-]{2,16}')
    ->middleware('throttle:billing-webhook')->withoutMiddleware(ThrottleRequests::class.':api')->name('subscriptions.billing.webhook');

Route::middleware(['auth:sanctum', 'space:organization'])->prefix('/org/{organization}/subscription')->whereUuid('organization')->group(function (): void {
    Route::middleware(['organization', 'throttle:120,1,org-subscription'])->group(function (): void {
        Route::get('/plans', ListBillingPlansController::class)->name('subscriptions.organization.plans');
        Route::get('/usage', ShowSubscriptionUsageController::class)->name('subscriptions.organization.usage');
    });
    Route::middleware(['organization:owner,admin', 'throttle:30,1,org-subscription-factures'])->get('/invoices', ListBillingInvoicesController::class)->name('subscriptions.organization.invoices');
    Route::middleware(['organization:owner,admin', 'two-factor', 'reauthenticated:two-factor', 'throttle:10,1,org-subscription-ecriture'])->group(function (): void {
        Route::post('/checkout', StartSubscriptionCheckoutController::class)->name('subscriptions.organization.checkout');
        Route::post('/hosted-checkout', StartHostedSubscriptionCheckoutController::class)->name('subscriptions.organization.hosted-checkout');
        Route::post('/change', ChangeSubscriptionPlanController::class)->name('subscriptions.organization.change');
        Route::post('/cancel', CancelSubscriptionController::class)->name('subscriptions.organization.cancel');
        Route::post('/resume', ResumeSubscriptionController::class)->name('subscriptions.organization.resume');
        Route::post('/portal', OpenBillingPortalController::class)->name('subscriptions.organization.portal');
    });
});
