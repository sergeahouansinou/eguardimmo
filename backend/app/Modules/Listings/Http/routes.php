<?php

declare(strict_types=1);

use App\Modules\Listings\Http\Controllers\Marketplace\AddFavoriteController;
use App\Modules\Listings\Http\Controllers\Marketplace\CountListingsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListAgenciesController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListAgencyListingsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListAgencyReviewsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListAgencyZonesController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListFavoritesController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListMyVisitRequestsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListReviewsController;
use App\Modules\Listings\Http\Controllers\Marketplace\MapListingsController;
use App\Modules\Listings\Http\Controllers\Marketplace\RemoveFavoriteController;
use App\Modules\Listings\Http\Controllers\Marketplace\SearchListingsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowAgencyController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowFavoriteController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowListingPhotoController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowMyReviewController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowPublicListingController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreAgencyReportController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreReportController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreReviewController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreVisitRequestController;
use App\Modules\Listings\Http\Controllers\Organization\AddListingPhotoController;
use App\Modules\Listings\Http\Controllers\Organization\AnswerLeadController;
use App\Modules\Listings\Http\Controllers\Organization\ArchiveListingController;
use App\Modules\Listings\Http\Controllers\Organization\ListLeadsController;
use App\Modules\Listings\Http\Controllers\Organization\ListListingsController;
use App\Modules\Listings\Http\Controllers\Organization\PublishListingController;
use App\Modules\Listings\Http\Controllers\Organization\RemoveListingPhotoController;
use App\Modules\Listings\Http\Controllers\Organization\ReopenLeadController;
use App\Modules\Listings\Http\Controllers\Organization\SearchCitiesController;
use App\Modules\Listings\Http\Controllers\Organization\ShowLeadController;
use App\Modules\Listings\Http\Controllers\Organization\ShowListingController;
use App\Modules\Listings\Http\Controllers\Organization\ShowListingOverviewController;
use App\Modules\Listings\Http\Controllers\Organization\StoreLeadController;
use App\Modules\Listings\Http\Controllers\Organization\StoreListingController;
use App\Modules\Listings\Http\Controllers\Organization\UpdateListingController;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;

$ref = '[a-z2-9]{12}';

Route::prefix('marketplace')->group(function () use ($ref): void {
    Route::middleware('throttle:marketplace-listings')->group(function () use ($ref): void {
        Route::get('/listings', SearchListingsController::class)->name('listings.index');
        Route::get('/listings/count', CountListingsController::class)->name('listings.count');
        Route::get('/listings/{ref}', ShowPublicListingController::class)->where('ref', $ref)->name('listings.show');
        Route::get('/listings/{ref}/reviews', ListReviewsController::class)->where('ref', $ref)->name('listings.reviews.index');
    });

    Route::get('/listings/map', MapListingsController::class)->middleware('throttle:marketplace-map')->name('listings.map');

    Route::middleware('throttle:marketplace-agencies')->group(function () use ($ref): void {
        Route::get('/agencies', ListAgenciesController::class)->name('listings.agencies.index');
        Route::get('/agency-zones', ListAgencyZonesController::class)->name('listings.agencies.zones');
        Route::get('/agencies/{ref}', ShowAgencyController::class)->where('ref', $ref)->name('listings.agencies.show');
        Route::get('/agencies/{ref}/listings', ListAgencyListingsController::class)->where('ref', $ref)->name('listings.agencies.listings');
        Route::get('/agencies/{ref}/reviews', ListAgencyReviewsController::class)->where('ref', $ref)->name('listings.agencies.reviews');
    });

    Route::get('/listings/{ref}/photos/{photo}', ShowListingPhotoController::class)->where('ref', $ref)->whereUuid('photo')->middleware('throttle:marketplace-photos')->withoutMiddleware(ThrottleRequests::class.':api')->name('listings.photos.show');

    Route::middleware(['auth:sanctum', 'no-operator-token', 'marketplace.traveler'])->group(function () use ($ref): void {
        Route::middleware('throttle:marketplace-favorites')->group(function () use ($ref): void {
            Route::get('/favorites', ListFavoritesController::class)->name('listings.favorites.index');
            Route::get('/favorites/{ref}', ShowFavoriteController::class)->where('ref', $ref)->name('listings.favorites.show');
            Route::put('/favorites/{ref}', AddFavoriteController::class)->where('ref', $ref)->name('listings.favorites.store');
            Route::delete('/favorites/{ref}', RemoveFavoriteController::class)->where('ref', $ref)->name('listings.favorites.destroy');
        });

        Route::get('/listings/{ref}/reviews/mine', ShowMyReviewController::class)->where('ref', $ref)->middleware('throttle:marketplace-reviews')->name('listings.reviews.mine');
        Route::post('/listings/{ref}/reviews', StoreReviewController::class)->where('ref', $ref)->middleware('throttle:marketplace-review-submit')->name('listings.reviews.store');
        Route::post('/agencies/{ref}/reports', StoreAgencyReportController::class)->where('ref', $ref)->middleware('throttle:marketplace-report-submit')->name('listings.agencies.reports.store');
        Route::post('/listings/{ref}/reports', StoreReportController::class)->where('ref', $ref)->middleware('throttle:marketplace-report-submit')->name('listings.reports.store');
        Route::get('/visit-requests', ListMyVisitRequestsController::class)->middleware('throttle:marketplace-visit-history')->name('listings.visit-requests.index');
        Route::post('/listings/{ref}/visit-requests', StoreVisitRequestController::class)->where('ref', $ref)->middleware('throttle:marketplace-visit-requests')->name('listings.visit-requests.store');
    });
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,manager', 'throttle:120,1,listings-org'])->prefix('org/{organization}/listings')->group(function (): void {
    Route::get('/', ListListingsController::class)->name('listings.organization.index');
    Route::post('/', StoreListingController::class)->name('listings.organization.store');
    Route::get('/overview', ShowListingOverviewController::class)->name('listings.organization.overview');
    Route::get('/cities', SearchCitiesController::class)->name('listings.organization.cities.index');
    Route::get('/leads', ListLeadsController::class)->name('listings.organization.leads.index');
    Route::post('/leads', StoreLeadController::class)->middleware('throttle:30,1,listings-lead-write')->name('listings.organization.leads.store');
    Route::get('/leads/{lead}', ShowLeadController::class)->name('listings.organization.leads.show');
    Route::post('/leads/{lead}/answer', AnswerLeadController::class)->name('listings.organization.leads.answer');
    Route::post('/leads/{lead}/reopen', ReopenLeadController::class)->name('listings.organization.leads.reopen');
    Route::get('/{listing}', ShowListingController::class)->whereUuid('listing')->name('listings.organization.show');
    Route::patch('/{listing}', UpdateListingController::class)->whereUuid('listing')->name('listings.organization.update');
    Route::post('/{listing}/publish', PublishListingController::class)->whereUuid('listing')->name('listings.organization.publish');
    Route::post('/{listing}/archive', ArchiveListingController::class)->whereUuid('listing')->name('listings.organization.archive');
    Route::post('/{listing}/photos', AddListingPhotoController::class)->whereUuid('listing')->middleware('throttle:30,1,listings-photo-write')->name('listings.organization.photos.store');
    Route::delete('/{listing}/photos/{photo}', RemoveListingPhotoController::class)->whereUuid(['listing', 'photo'])->middleware('throttle:30,1,listings-photo-write')->name('listings.organization.photos.destroy');
});
