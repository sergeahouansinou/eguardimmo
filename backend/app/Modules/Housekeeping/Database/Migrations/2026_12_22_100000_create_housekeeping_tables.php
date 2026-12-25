<?php

declare(strict_types=1);

use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\RoomCondition;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('housekeeping_tasks', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('reference', 9);
            $table->uuid('property_id');
            $table->uuid('unit_id')->nullable();
            $table->string('cleaning_type', 12);
            $table->string('priority', 8)->default(Priority::Normal->value);
            $table->string('status', 12)->default(TaskStatus::Pending->value);
            $table->date('scheduled_on');
            $table->uuid('assignee_user_id')->nullable();
            $table->dateTime('assigned_at', 6)->nullable();
            $table->dateTime('started_at', 6)->nullable();
            $table->dateTime('completed_at', 6)->nullable();
            $table->dateTime('inspected_at', 6)->nullable();
            $table->uuid('inspected_by_user_id')->nullable();
            $table->string('notes', 1000)->nullable();
            $table->uuid('client_id')->nullable();
            $table->uuid('created_by_user_id');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id'], 'housekeeping_tasks_org_id_unique');
            $table->unique(['organization_id', 'reference'], 'housekeeping_tasks_org_reference_unique');
            $table->unique(['organization_id', 'client_id'], 'housekeeping_tasks_org_client_unique');
            $table->index(['organization_id', 'scheduled_on', 'id'], 'housekeeping_tasks_org_scheduled_idx');
            $table->index(['organization_id', 'status', 'assignee_user_id'], 'housekeeping_tasks_org_status_idx');
        });

        Schema::create('housekeeping_task_items', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('task_id');
            $table->unsignedSmallInteger('position');
            $table->string('label', 120);
            $table->dateTime('done_at', 6)->nullable();
            $table->datetimes(6);

            $table->unique(['task_id', 'position'], 'housekeeping_items_task_position_unique');
            $table->foreign(['organization_id', 'task_id'], 'housekeeping_items_task_fk')->references(['organization_id', 'id'])->on('housekeeping_tasks');
        });

        Schema::create('housekeeping_room_states', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('unit_id');
            $table->string('condition', 14)->default(RoomCondition::Clean->value);
            $table->string('note', 120)->nullable();
            $table->dateTime('last_cleaned_at', 6)->nullable();
            $table->datetimes(6);

            $table->unique(['organization_id', 'unit_id'], 'housekeeping_rooms_org_unit_unique');
        });

        Checks::add('housekeeping_tasks', 'cleaning_type', Checks::enum('cleaning_type', CleaningType::class));
        Checks::add('housekeeping_tasks', 'priority', Checks::enum('priority', Priority::class));
        Checks::add('housekeeping_tasks', 'status', Checks::enum('status', TaskStatus::class));
        Checks::add('housekeeping_tasks', 'inspected_at', "(status = 'inspected') = (inspected_at IS NOT NULL)");
        // « condition » est un mot réservé MySQL, invisible sous SQLite.
        Checks::add('housekeeping_room_states', 'condition', Checks::enum('`condition`', RoomCondition::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('housekeeping_task_items');
        Schema::dropIfExists('housekeeping_tasks');
        Schema::dropIfExists('housekeeping_room_states');
    }
};
