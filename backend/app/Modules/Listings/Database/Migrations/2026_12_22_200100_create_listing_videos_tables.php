<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\VideoReportReason;
use App\Modules\Listings\Enums\VideoStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listing_videos', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->string('public_ref', 12)->unique();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->foreignUuid('listing_id')->constrained('listings');
            $table->uuid('uploaded_by');
            $table->string('caption', 500)->nullable();
            $table->string('path', 64);
            $table->string('poster_path', 64)->nullable();
            $table->string('mime_type', 24);
            $table->unsignedBigInteger('size_bytes');
            $table->unsignedSmallInteger('duration_seconds');
            $table->string('status', 12)->default(VideoStatus::Published->value);
            $table->dateTime('removed_at', 6)->nullable();
            $table->datetimes(6);

            $table->index(['status', 'id'], 'listing_videos_feed_idx');
            $table->index(['listing_id', 'status'], 'listing_videos_listing_status_idx');
            $table->index(['organization_id', 'status'], 'listing_videos_org_status_idx');
        });

        foreach (['video_likes', 'video_saves', 'video_shares'] as $nom) {
            Schema::create($nom, function (Blueprint $table) use ($nom): void {
                $table->uuid('id')->primary();
                $table->foreignUuid('video_id')->constrained('listing_videos');
                $table->uuid('user_id');
                $table->datetimes(6);

                $table->unique(['video_id', 'user_id'], "{$nom}_video_user_unique");
                $table->index(['user_id', 'created_at'], "{$nom}_user_idx");
            });
        }

        Schema::create('video_comments', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('video_id')->constrained('listing_videos');
            $table->uuid('user_id');
            $table->uuid('parent_id')->nullable();
            $table->string('body', 500);
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->foreign('parent_id', 'video_comments_parent_fk')->references('id')->on('video_comments');
            $table->index(['video_id', 'deleted_at', 'id'], 'video_comments_video_idx');
            $table->index(['parent_id'], 'video_comments_parent_idx');
            $table->index(['user_id', 'created_at'], 'video_comments_user_idx');
        });

        Schema::create('video_reports', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('video_id')->constrained('listing_videos');
            $table->uuid('user_id');
            $table->string('reason', 16);
            $table->text('details')->nullable();
            $table->string('status', 12)->default(ReportStatus::Open->value);
            $table->datetimes(6);

            $table->unique(['video_id', 'user_id'], 'video_reports_video_user_unique');
            $table->index(['status', 'created_at'], 'video_reports_status_idx');
            $table->index(['user_id', 'created_at'], 'video_reports_user_idx');
        });

        Checks::add('listing_videos', 'status', Checks::enum('status', VideoStatus::class));
        Checks::add('listing_videos', 'duration', 'duration_seconds BETWEEN 1 AND 120');
        Checks::add('video_reports', 'reason', Checks::enum('reason', VideoReportReason::class));
        Checks::add('video_reports', 'status', Checks::enum('status', ReportStatus::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('video_reports');
        Schema::dropIfExists('video_comments');
        Schema::dropIfExists('video_shares');
        Schema::dropIfExists('video_saves');
        Schema::dropIfExists('video_likes');
        Schema::dropIfExists('listing_videos');
    }
};
