<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listing_photos', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('listing_id')->constrained('listings');
            $table->string('path', 64);
            $table->unsignedSmallInteger('position');
            $table->datetimes(6);

            $table->unique(['listing_id', 'position'], 'listing_photos_listing_position_unique');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('listing_photos');
    }
};
