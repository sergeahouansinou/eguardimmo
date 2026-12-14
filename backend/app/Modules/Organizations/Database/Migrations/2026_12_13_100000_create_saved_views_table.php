<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('saved_views', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->foreignUuid('user_id')->constrained('users');
            $table->string('screen', 40);
            $table->string('name', 60);
            $table->json('filters');
            $table->boolean('is_shared')->default(false);
            $table->datetimes(6);

            $table->unique(['organization_id', 'user_id', 'screen', 'name']);
            $table->index(['organization_id', 'screen', 'is_shared']);
            $table->index(['user_id', 'is_shared']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('saved_views');
    }
};
