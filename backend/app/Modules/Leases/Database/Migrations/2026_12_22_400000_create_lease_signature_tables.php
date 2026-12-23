<?php

declare(strict_types=1);

use App\Modules\Leases\Enums\SignatureEventKind;
use App\Modules\Leases\Enums\SignatureKind;
use App\Modules\Leases\Enums\SignatureRefusalReason;
use App\Modules\Leases\Enums\SignatureRequestStatus;
use App\Shared\Database\Checks;
use App\Shared\Database\RowGuards;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const array COLONNES_FIGEES = ['id', 'organization_id', 'lease_id', 'party_id', 'signer_user_id', 'lease_lock_version', 'document_file_id', 'document_name', 'document_sha256', 'document_size', 'document_pages', 'facts', 'sent_by_user_id', 'expires_at', 'created_at'];

    private const array COLONNES_JOURNAL = ['id', 'organization_id', 'signature_request_id', 'kind', 'actor_user_id', 'ip', 'user_agent', 'reauth_method', 'document_sha256', 'data', 'occurred_at'];

    public function up(): void
    {
        Schema::create('lease_signature_requests', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('lease_id');
            $table->uuid('party_id');
            $table->foreignUuid('signer_user_id')->constrained('users');
            $table->string('status', 16);
            $table->unsignedInteger('lease_lock_version');
            $table->uuid('document_file_id');
            $table->string('document_name', 120);
            $table->char('document_sha256', 64);
            $table->unsignedInteger('document_size');
            $table->unsignedSmallInteger('document_pages')->nullable();
            $table->json('facts');
            $table->foreignUuid('sent_by_user_id')->constrained('users');
            $table->dateTime('expires_at', 6);
            $table->dateTime('signed_at', 6)->nullable();
            $table->string('signature_kind', 16)->nullable();
            $table->string('signed_name', 160)->nullable();
            $table->dateTime('refused_at', 6)->nullable();
            $table->string('refusal_reason', 24)->nullable();
            $table->text('refusal_note')->nullable();
            $table->dateTime('closed_at', 6)->nullable();
            $table->string('live_key', 73)->nullable()->virtualAs($this->liveKey());
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique('live_key', 'lease_signature_live_unique');
            $table->index(['signer_user_id', 'status', 'created_at'], 'lease_signature_signer_idx');
            $table->index(['organization_id', 'lease_id', 'status'], 'lease_signature_lease_idx');
            $table->index(['status', 'expires_at'], 'lease_signature_expiry_idx');
            $table->foreign(['organization_id', 'lease_id'])->references(['organization_id', 'id'])->on('leases');
        });

        Checks::add('lease_signature_requests', 'status', Checks::enum('status', SignatureRequestStatus::class));
        Checks::add('lease_signature_requests', 'signature_kind', Checks::enum('signature_kind', SignatureKind::class, nullable: true));
        Checks::add('lease_signature_requests', 'refusal_reason', Checks::enum('refusal_reason', SignatureRefusalReason::class, nullable: true));

        Schema::create('lease_signature_events', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('signature_request_id');
            $table->string('kind', 16);
            $table->uuid('actor_user_id')->nullable();
            $table->string('ip', 45)->nullable();
            $table->string('user_agent', 255)->nullable();
            $table->string('reauth_method', 16)->nullable();
            $table->char('document_sha256', 64)->nullable();
            $table->json('data')->nullable();
            $table->dateTime('occurred_at', 6);

            $table->index(['organization_id', 'signature_request_id', 'occurred_at'], 'lease_signature_events_idx');
            $table->foreign(['organization_id', 'signature_request_id'], 'lease_signature_events_request_fk')->references(['organization_id', 'id'])->on('lease_signature_requests');
        });

        Checks::add('lease_signature_events', 'kind', Checks::enum('kind', SignatureEventKind::class));

        RowGuards::install([
            ['lease_signature_requests_figee', 'BEFORE UPDATE', 'lease_signature_requests', RowGuards::changed(self::COLONNES_FIGEES), 'lease_signature_requests : colonnes figees'],
            ['lease_signature_requests_close', 'BEFORE UPDATE', 'lease_signature_requests', "OLD.status <> 'pending'", 'lease_signature_requests : demande close'],
            ['lease_signature_requests_sans_suppression', 'BEFORE DELETE', 'lease_signature_requests', '1 = 1', 'lease_signature_requests ne se supprime pas'],
            ...RowGuards::frozenExcept('lease_signature_events', self::COLONNES_JOURNAL, []),
        ]);
    }

    public function down(): void
    {
        Schema::dropIfExists('lease_signature_events');
        Schema::dropIfExists('lease_signature_requests');
    }

    private function liveKey(): string
    {
        $concat = DB::getDriverName() === 'sqlite' ? "lease_id || '|' || party_id" : "CONCAT(lease_id, '|', party_id)";

        return "CASE WHEN status = 'pending' THEN {$concat} END";
    }
};
