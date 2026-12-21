<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('listing_leads', function (Blueprint $table): void {
            $table->dateTime('answered_at', 6)->nullable();
            $table->uuid('event_id')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('listing_leads', function (Blueprint $table): void {
            $table->dropColumn(['answered_at', 'event_id']);
        });
    }
};
