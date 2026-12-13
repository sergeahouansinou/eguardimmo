<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('unit_photos', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('unit_id');
            $table->uuid('stored_file_id');
            $table->unsignedSmallInteger('position');
            $table->boolean('is_cover')->default(false);
            $table->string('cover_unit_key', 36)->nullable()->storedAs('CASE WHEN is_cover = 1 THEN unit_id END');
            $table->string('caption', 160)->nullable();
            $table->datetimes(6);

            $table->unique('stored_file_id');
            $table->unique('cover_unit_key', 'unit_photos_single_cover');
            $table->index(['unit_id', 'position']);
            $table->foreign(['organization_id', 'unit_id'], 'unit_photos_unit_fk')->references(['organization_id', 'id'])->on('units');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('unit_photos');
    }
};
