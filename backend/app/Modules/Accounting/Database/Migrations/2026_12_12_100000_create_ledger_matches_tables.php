<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('ledger_matches', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('account_id');
            $table->uuid('party_id')->nullable();
            $table->char('currency', 3);
            $table->unsignedInteger('sequence');
            $table->datetimes(6);

            $table->unique(['organization_id', 'account_id', 'sequence']);
            $table->index(['organization_id', 'account_id', 'party_id']);
            $table->foreign(['organization_id', 'account_id'])->references(['organization_id', 'id'])->on('accounts');
        });

        Schema::create('ledger_match_lines', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->foreignUuid('ledger_match_id')->constrained('ledger_matches');
            $table->foreignUuid('journal_line_id')->constrained('journal_lines');
            $table->datetimes(6);

            $table->unique('journal_line_id');
            $table->index(['organization_id', 'ledger_match_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('ledger_match_lines');
        Schema::dropIfExists('ledger_matches');
    }
};
