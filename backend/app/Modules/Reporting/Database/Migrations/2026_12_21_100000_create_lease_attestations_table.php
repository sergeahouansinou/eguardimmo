<?php

declare(strict_types=1);

use App\Modules\Reporting\Enums\AttestationType;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('lease_attestation_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->primary()->constrained('organizations');
            $table->unsignedInteger('last_value');
        });

        Schema::create('lease_attestations', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('lease_id');
            $table->string('type', 16);
            $table->date('period_start')->nullable();
            $table->date('period_end')->nullable();
            $table->date('as_of')->nullable();
            $table->string('number', 20);
            $table->uuid('issued_document_id');
            $table->uuid('stored_file_id');
            $table->char('fingerprint', 64);
            $table->json('snapshot');
            $table->char('currency', 3);
            $table->bigInteger('rent_amount')->nullable();
            $table->bigInteger('charges_amount')->nullable();
            $table->bigInteger('total_amount')->nullable();
            $table->string('idempotency_key', 120);
            $table->char('request_hash', 64);
            $table->uuid('created_by_user_id')->nullable();
            $table->dateTime('issued_at', 6);
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'number']);
            $table->unique(['organization_id', 'idempotency_key']);
            $table->index(['organization_id', 'lease_id', 'issued_at'], 'lease_attestations_org_lease_issued_index');
            $table->index(['organization_id', 'issued_at']);
        });

        Checks::add('lease_attestations', 'type', Checks::enum('type', AttestationType::class));
        Checks::add('lease_attestations', 'currency', Checks::uppercase('currency', 3));
    }

    public function down(): void
    {
        Schema::dropIfExists('lease_attestations');
        Schema::dropIfExists('lease_attestation_sequences');
    }
};
