<?php

declare(strict_types=1);

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payment_accounts', function (Blueprint $table): void {
            $table->unique(['provider', 'provider_account_id'], 'payment_accounts_provider_account_unique');
        });
    }

    public function down(): void
    {
        Schema::table('payment_accounts', function (Blueprint $table): void {
            $table->dropUnique('payment_accounts_provider_account_unique');
        });
    }
};
