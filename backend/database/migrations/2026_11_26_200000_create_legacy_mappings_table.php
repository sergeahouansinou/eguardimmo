<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('legacy_mappings', function (Blueprint $table): void {
            $table->string('source_table', 64);
            $table->string('source_id', 64);
            $table->string('target', 40);
            $table->uuid('target_id')->index();
            $table->string('module', 32);
            $table->timestamp('imported_at');

            $table->primary(['source_table', 'source_id', 'target']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('legacy_mappings');
    }
};
