<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_public_profiles', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->char('public_ref', 12);
            $table->boolean('listed')->default(false);
            $table->boolean('show_phone')->default(false);
            $table->boolean('show_email')->default(false);
            $table->dateTime('verified_at', 6)->nullable();
            $table->datetimes(6);

            $table->unique('organization_id');
            $table->unique('public_ref');
            $table->index('listed');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_public_profiles');
    }
};
