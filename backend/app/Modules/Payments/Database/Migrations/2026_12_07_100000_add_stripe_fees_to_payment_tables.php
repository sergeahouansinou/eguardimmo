<?php

declare(strict_types=1);

use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('payment_fee_schedules', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->char('country', 2);
            $table->char('currency', 3);
            $table->unsignedBigInteger('amount_excl_tax');
            $table->unsignedInteger('vat_rate_pcm');
            $table->dateTime('effective_from', 6);
            $table->uuid('created_by_user_id')->nullable();
            $table->timestamps(6);

            $table->unique(['country', 'effective_from'], 'payment_fee_schedules_unique');
        });

        Checks::add('payment_fee_schedules', 'vat_rate', 'vat_rate_pcm <= 100000');

        Schema::table('online_payments', function (Blueprint $table): void {
            $table->string('provider_account_id', 120)->nullable()->after('provider_reference');
            $table->text('client_secret')->nullable()->after('checkout_url');
            $table->foreignUuid('fee_schedule_id')->nullable()->after('client_secret')->constrained('payment_fee_schedules');
            $table->unsignedBigInteger('application_fee')->nullable()->after('fee_schedule_id');
            $table->unsignedBigInteger('provider_fee')->nullable()->after('application_fee');
            $table->unsignedBigInteger('net_amount')->nullable()->after('provider_fee');
            $table->dateTime('fees_recorded_at', 6)->nullable()->after('net_amount');
        });

        DB::table('payment_fee_schedules')->insert([
            'id' => Str::uuid7()->toString(),
            'country' => 'FR',
            'currency' => 'EUR',
            'amount_excl_tax' => 90,
            'vat_rate_pcm' => 20000,
            'effective_from' => '2026-01-01 00:00:00.000000',
            'created_by_user_id' => null,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        Schema::table('online_payments', function (Blueprint $table): void {
            $table->dropConstrainedForeignId('fee_schedule_id');
            $table->dropColumn(['provider_account_id', 'client_secret', 'application_fee', 'provider_fee', 'net_amount', 'fees_recorded_at']);
        });

        Schema::dropIfExists('payment_fee_schedules');
    }
};
