<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('recovery_reminder_batches', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('author_user_id');
            $table->string('idempotency_key', 64);
            $table->char('fingerprint', 64);
            $table->json('results');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'author_user_id', 'idempotency_key'], 'recovery_reminder_batches_key_unique');
        });

        Schema::create('recovery_reminders', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('batch_id');
            $table->uuid('lease_id');
            $table->uuid('party_id');
            $table->date('reminded_on');
            $table->date('due_date');
            $table->char('currency', 3);
            $table->unsignedBigInteger('amount_due');
            $table->uuid('act_id')->nullable();
            $table->uuid('sent_by_user_id');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'lease_id', 'party_id', 'reminded_on'], 'recovery_reminders_daily_unique');
            $table->foreign(['organization_id', 'batch_id'])->references(['organization_id', 'id'])->on('recovery_reminder_batches');
            $table->foreign(['organization_id', 'act_id'])->references(['organization_id', 'id'])->on('recovery_acts');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('recovery_reminders');
        Schema::dropIfExists('recovery_reminder_batches');
    }
};
