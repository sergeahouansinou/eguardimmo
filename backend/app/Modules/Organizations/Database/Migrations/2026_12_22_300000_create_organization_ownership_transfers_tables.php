<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\OwnershipTransferEventKind;
use App\Modules\Organizations\Enums\OwnershipTransferStatus;
use App\Shared\Database\Checks;
use App\Shared\Database\RowGuards;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const array COLONNES_TRANSFERT = ['id', 'organization_id', 'from_member_id', 'to_member_id', 'from_user_id', 'to_user_id', 'status', 'reason', 'refusal_reason', 'initiated_at', 'expires_at', 'responded_at', 'created_at', 'updated_at'];

    private const array COLONNES_JOURNAL = ['id', 'organization_id', 'transfer_id', 'kind', 'actor_user_id', 'ip_hash', 'user_agent', 'occurred_at'];

    public function up(): void
    {
        Schema::create('organization_ownership_transfers', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->foreignUuid('from_member_id')->constrained('organization_members');
            $table->foreignUuid('to_member_id')->constrained('organization_members');
            $table->foreignUuid('from_user_id')->constrained('users');
            $table->foreignUuid('to_user_id')->constrained('users');
            $table->string('status', 16);
            $table->string('reason', 500)->nullable();
            $table->string('refusal_reason', 500)->nullable();
            $table->dateTime('initiated_at', 6);
            $table->dateTime('expires_at', 6);
            $table->dateTime('responded_at', 6)->nullable();
            $table->uuid('open_organization_id')->nullable()->virtualAs("CASE WHEN status = 'pending' THEN organization_id END")->unique('org_ownership_transfers_open_unique');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->index(['to_user_id', 'status'], 'org_ownership_transfers_to_idx');
            $table->index(['organization_id', 'initiated_at'], 'org_ownership_transfers_org_idx');
            $table->index(['status', 'expires_at'], 'org_ownership_transfers_expiry_idx');
        });

        Checks::add('organization_ownership_transfers', 'status', Checks::enum('status', OwnershipTransferStatus::class));
        Checks::add('organization_ownership_transfers', 'distinct_members', 'from_member_id <> to_member_id');
        Checks::add('organization_ownership_transfers', 'responded', "(status = 'pending' OR responded_at IS NOT NULL)");

        Schema::create('organization_ownership_transfer_events', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('transfer_id');
            $table->string('kind', 16);
            $table->uuid('actor_user_id')->nullable();
            $table->char('ip_hash', 64)->nullable();
            $table->string('user_agent', 120)->nullable();
            $table->dateTime('occurred_at', 6);

            $table->index(['organization_id', 'transfer_id', 'occurred_at'], 'org_ownership_events_idx');
            $table->foreign(['organization_id', 'transfer_id'], 'org_ownership_events_transfer_fk')->references(['organization_id', 'id'])->on('organization_ownership_transfers');
        });

        Checks::add('organization_ownership_transfer_events', 'kind', Checks::enum('kind', OwnershipTransferEventKind::class));

        RowGuards::install([
            ...RowGuards::frozenExcept('organization_ownership_transfers', self::COLONNES_TRANSFERT, ['status', 'refusal_reason', 'responded_at', 'updated_at']),
            ...RowGuards::frozenExcept('organization_ownership_transfer_events', self::COLONNES_JOURNAL, []),
        ]);
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_ownership_transfer_events');
        Schema::dropIfExists('organization_ownership_transfers');
    }
};
