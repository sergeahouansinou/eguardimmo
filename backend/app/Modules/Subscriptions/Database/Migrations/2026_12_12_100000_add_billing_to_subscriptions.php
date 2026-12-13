<?php

declare(strict_types=1);

use App\Modules\Subscriptions\Enums\BillingInterval;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('subscriptions', function (Blueprint $table): void {
            $table->string('billing_interval', 8)->nullable()->after('currency');
            $table->boolean('cancel_at_period_end')->default(false)->after('billing_interval');
            $table->string('billing_provider', 16)->nullable()->after('cancel_at_period_end');
            $table->string('provider_customer_id', 64)->nullable()->after('billing_provider');
            $table->string('provider_subscription_id', 64)->nullable()->after('provider_customer_id');

            $table->unique(['billing_provider', 'provider_customer_id'], 'subscriptions_provider_customer_unique');
            $table->unique(['billing_provider', 'provider_subscription_id'], 'subscriptions_provider_subscription_unique');
        });

        Schema::create('billing_provider_events', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->string('provider', 16);
            $table->string('event_id', 120);
            $table->string('type', 60);
            $table->dateTime('received_at', 6);
            $table->dateTime('processed_at', 6)->nullable();

            $table->unique(['provider', 'event_id'], 'billing_provider_events_unique');
        });

        Checks::add('subscriptions', 'billing_interval', Checks::enum('billing_interval', BillingInterval::class, nullable: true));
    }

    public function down(): void
    {
        Schema::dropIfExists('billing_provider_events');

        if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement('ALTER TABLE subscriptions DROP CHECK subscriptions_billing_interval_check');
        }

        Schema::table('subscriptions', function (Blueprint $table): void {
            $table->dropUnique('subscriptions_provider_customer_unique');
            $table->dropUnique('subscriptions_provider_subscription_unique');
            $table->dropColumn(['billing_interval', 'cancel_at_period_end', 'billing_provider', 'provider_customer_id', 'provider_subscription_id']);
        });
    }
};
