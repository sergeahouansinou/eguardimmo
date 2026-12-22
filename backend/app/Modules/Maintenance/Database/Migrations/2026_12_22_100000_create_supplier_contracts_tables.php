<?php

declare(strict_types=1);

use App\Modules\Maintenance\Enums\ContractFrequency;
use App\Modules\Maintenance\Enums\ContractStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('supplier_contract_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->unsignedSmallInteger('year');
            $table->unsignedInteger('last_value')->default(0);

            $table->primary(['organization_id', 'year']);
        });

        Schema::create('supplier_contracts', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('supplier_profile_id');
            $table->uuid('property_id')->nullable();
            $table->string('reference', 20);
            $table->string('title', 160);
            $table->string('description', 1000)->nullable();
            $table->string('status', 12);
            $table->string('frequency', 12);
            $table->unsignedBigInteger('amount_minor');
            $table->char('currency', 3);
            $table->date('starts_on');
            $table->date('ends_on')->nullable();
            $table->boolean('auto_renew')->default(false);
            $table->unsignedSmallInteger('renewal_notice_days')->nullable();
            $table->string('contact_name', 120)->nullable();
            $table->uuid('stored_file_id')->nullable();
            $table->uuid('renews_contract_id')->nullable();
            $table->uuid('created_by_user_id')->nullable();
            $table->dateTime('terminated_at', 6)->nullable();
            $table->unsignedInteger('lock_version')->default(1);
            $table->softDeletes('deleted_at', 6);
            $table->datetimes(6);

            $table->unique(['organization_id', 'reference']);
            $table->index(['organization_id', 'status', 'starts_on']);
            $table->index(['organization_id', 'supplier_profile_id']);
            $table->foreign(['organization_id', 'supplier_profile_id'])->references(['organization_id', 'id'])->on('supplier_profiles');
        });

        Checks::add('supplier_contracts', 'status', Checks::enum('status', ContractStatus::class));
        Checks::add('supplier_contracts', 'frequency', Checks::enum('frequency', ContractFrequency::class));
        Checks::add('supplier_contracts', 'currency', Checks::uppercase('currency', 3));
        Checks::add('supplier_contracts', 'period', 'ends_on IS NULL OR ends_on >= starts_on');
        Checks::add('supplier_contracts', 'amount', 'amount_minor > 0');
    }

    public function down(): void
    {
        Schema::dropIfExists('supplier_contracts');
        Schema::dropIfExists('supplier_contract_sequences');
    }
};
