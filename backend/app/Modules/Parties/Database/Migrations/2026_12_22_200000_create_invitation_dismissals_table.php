<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('invitation_dismissals', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained('users')->cascadeOnDelete();
            $table->uuid('invitation_id');
            $table->string('kind', 8);
            $table->dateTime('dismissed_at', 6);
            $table->datetimes(6);

            $table->unique(['user_id', 'invitation_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('invitation_dismissals');
    }
};
