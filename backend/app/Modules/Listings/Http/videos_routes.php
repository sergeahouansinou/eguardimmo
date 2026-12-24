<?php

declare(strict_types=1);

use App\Modules\Listings\Http\Controllers\Marketplace\DeleteVideoCommentController;
use App\Modules\Listings\Http\Controllers\Marketplace\DeleteVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\LikeVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListVideoCommentsController;
use App\Modules\Listings\Http\Controllers\Marketplace\ListVideosController;
use App\Modules\Listings\Http\Controllers\Marketplace\SaveVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShareVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\ShowVideoPosterController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreVideoCommentController;
use App\Modules\Listings\Http\Controllers\Marketplace\StoreVideoReportController;
use App\Modules\Listings\Http\Controllers\Marketplace\StreamVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\UnlikeVideoController;
use App\Modules\Listings\Http\Controllers\Marketplace\UnsaveVideoController;
use App\Modules\Listings\Http\Controllers\Organization\ListListingVideosController;
use App\Modules\Listings\Http\Controllers\Organization\RemoveListingVideoController;
use App\Modules\Listings\Http\Controllers\Organization\StoreListingVideoController;
use Illuminate\Routing\Middleware\ThrottleRequests;
use Illuminate\Support\Facades\Route;

$ref = '[a-z2-9]{12}';

Route::prefix('marketplace')->group(function () use ($ref): void {
    Route::middleware('throttle:marketplace-videos')->withoutMiddleware(ThrottleRequests::class.':api')->group(function () use ($ref): void {
        Route::get('/videos', ListVideosController::class)->name('listings.videos.index');
        Route::get('/videos/{ref}', ShowVideoController::class)->where('ref', $ref)->name('listings.videos.show');
        Route::get('/videos/{ref}/comments', ListVideoCommentsController::class)->where('ref', $ref)->name('listings.videos.comments.index');
    });

    Route::middleware('throttle:marketplace-video-stream')->withoutMiddleware(ThrottleRequests::class.':api')->group(function () use ($ref): void {
        Route::get('/videos/{ref}/stream', StreamVideoController::class)->where('ref', $ref)->name('listings.videos.stream');
        Route::get('/videos/{ref}/poster', ShowVideoPosterController::class)->where('ref', $ref)->name('listings.videos.poster');
    });

    Route::middleware(['auth:sanctum', 'no-operator-token', 'marketplace.traveler'])->group(function () use ($ref): void {
        Route::middleware('throttle:marketplace-video-interactions')->group(function () use ($ref): void {
            Route::put('/videos/{ref}/like', LikeVideoController::class)->where('ref', $ref)->name('listings.videos.like.store');
            Route::delete('/videos/{ref}/like', UnlikeVideoController::class)->where('ref', $ref)->name('listings.videos.like.destroy');
            Route::put('/videos/{ref}/save', SaveVideoController::class)->where('ref', $ref)->name('listings.videos.save.store');
            Route::delete('/videos/{ref}/save', UnsaveVideoController::class)->where('ref', $ref)->name('listings.videos.save.destroy');
            Route::post('/videos/{ref}/share', ShareVideoController::class)->where('ref', $ref)->name('listings.videos.share');
            Route::delete('/videos/{ref}', DeleteVideoController::class)->where('ref', $ref)->name('listings.videos.destroy');
        });

        Route::middleware('throttle:marketplace-video-comments')->group(function () use ($ref): void {
            Route::post('/videos/{ref}/comments', StoreVideoCommentController::class)->where('ref', $ref)->name('listings.videos.comments.store');
            Route::delete('/videos/{ref}/comments/{comment}', DeleteVideoCommentController::class)->where('ref', $ref)->name('listings.videos.comments.destroy');
        });

        Route::post('/videos/{ref}/reports', StoreVideoReportController::class)->where('ref', $ref)->middleware('throttle:marketplace-video-report')->name('listings.videos.reports.store');
    });
});

Route::middleware(['auth:sanctum', 'space:organization', 'organization:owner,admin,manager'])->prefix('org/{organization}')->group(function (): void {
    Route::get('/listings/{listing}/videos', ListListingVideosController::class)->whereUuid('listing')->middleware('throttle:120,1,listings-video-read')->name('listings.organization.videos.index');
    Route::post('/listings/{listing}/videos', StoreListingVideoController::class)->whereUuid('listing')->middleware('throttle:listings-video-upload')->name('listings.organization.videos.store');
    Route::delete('/videos/{video}', RemoveListingVideoController::class)->whereUuid('video')->middleware('throttle:30,1,listings-video-write')->name('listings.organization.videos.destroy');
});
