<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ReviewStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listing_reviews', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('listing_id')->constrained('listings');
            $table->uuid('user_id');
            $table->unsignedTinyInteger('rating');
            $table->text('comment')->nullable();
            $table->string('status', 12)->default(ReviewStatus::Pending->value);
            $table->boolean('verified_stay')->default(false);
            $table->datetimes(6);

            $table->unique(['listing_id', 'user_id'], 'listing_reviews_listing_user_unique');
            $table->index(['listing_id', 'status', 'created_at'], 'listing_reviews_listing_status_idx');
            $table->index(['user_id', 'created_at'], 'listing_reviews_user_idx');
        });

        Checks::add('listing_reviews', 'rating', 'rating BETWEEN 1 AND 5');
        Checks::add('listing_reviews', 'status', Checks::enum('status', ReviewStatus::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('listing_reviews');
    }
};
