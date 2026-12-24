<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('listings', function (Blueprint $table): void {
            $table->uuid('live_unit_key')->nullable()->virtualAs("CASE WHEN status <> 'archived' THEN unit_id END");
            $table->unique('live_unit_key', 'listings_live_unit_unique');
            $table->index(['organization_id', 'unit_id'], 'listings_org_unit_idx');
        });
    }

    public function down(): void
    {
        Schema::table('listings', function (Blueprint $table): void {
            $table->dropUnique('listings_live_unit_unique');
            $table->dropIndex('listings_org_unit_idx');
            $table->dropColumn('live_unit_key');
        });
    }
};
