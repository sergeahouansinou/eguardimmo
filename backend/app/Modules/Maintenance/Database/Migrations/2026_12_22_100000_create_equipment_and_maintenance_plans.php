<?php

declare(strict_types=1);

use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Modules\Maintenance\Enums\PlanFrequency;
use App\Modules\Maintenance\Enums\Priority;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('equipment_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->primary()->constrained('organizations');
            $table->unsignedInteger('last_value')->default(0);
        });

        Schema::create('maintenance_plan_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->primary()->constrained('organizations');
            $table->unsignedInteger('last_value')->default(0);
        });

        Schema::create('equipment', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('reference', 12);
            $table->uuid('property_id');
            $table->uuid('unit_id')->nullable();
            $table->string('name', 120);
            $table->string('brand', 120)->nullable();
            $table->string('model', 120)->nullable();
            $table->string('serial_number', 120)->nullable();
            $table->string('category', 16);
            $table->string('status', 20)->default(EquipmentStatus::Operational->value);
            $table->date('installed_on')->nullable();
            $table->date('warranty_ends_on')->nullable();
            $table->string('notes', 1000)->nullable();
            $table->uuid('created_by_user_id')->nullable();
            $table->string('idempotency_key', 120)->nullable();
            $table->char('request_hash', 64)->nullable();
            $table->unsignedInteger('lock_version')->default(1);
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'reference']);
            $table->unique(['organization_id', 'idempotency_key']);
            $table->index(['organization_id', 'property_id']);
            $table->index(['organization_id', 'status']);
        });

        Schema::create('maintenance_plans', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('reference', 12);
            $table->uuid('equipment_id');
            $table->string('title', 120);
            $table->string('description', 1000)->nullable();
            $table->string('frequency', 12);
            $table->string('priority', 8)->default(Priority::Normal->value);
            $table->unsignedSmallInteger('estimated_minutes')->nullable();
            $table->uuid('assignee_user_id')->nullable();
            $table->boolean('is_active')->default(true);
            $table->date('next_due_on');
            $table->date('last_run_on')->nullable();
            $table->string('notes', 1000)->nullable();
            $table->uuid('created_by_user_id')->nullable();
            $table->string('idempotency_key', 120)->nullable();
            $table->char('request_hash', 64)->nullable();
            $table->unsignedInteger('lock_version')->default(1);
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'reference']);
            $table->unique(['organization_id', 'idempotency_key']);
            $table->index(['organization_id', 'is_active', 'next_due_on'], 'maintenance_plans_org_due_index');
            $table->index(['organization_id', 'equipment_id'], 'maintenance_plans_org_equipment_index');
            $table->foreign(['organization_id', 'equipment_id'], 'maintenance_plans_org_equipment_foreign')->references(['organization_id', 'id'])->on('equipment');
        });

        Schema::create('maintenance_plan_items', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('maintenance_plan_id');
            $table->unsignedSmallInteger('position');
            $table->string('label', 200);
            $table->datetimes(6);

            $table->unique(['maintenance_plan_id', 'position'], 'maintenance_plan_items_plan_position_unique');
            $table->foreign(['organization_id', 'maintenance_plan_id'], 'maintenance_plan_items_org_plan_foreign')->references(['organization_id', 'id'])->on('maintenance_plans');
        });

        Schema::create('intervention_checklist_items', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('intervention_id');
            $table->unsignedSmallInteger('position');
            $table->string('label', 200);
            $table->boolean('done')->default(false);
            $table->dateTime('done_at', 6)->nullable();
            $table->uuid('done_by_user_id')->nullable();
            $table->datetimes(6);

            $table->unique(['intervention_id', 'position'], 'intervention_checklist_items_position_unique');
            $table->foreign(['organization_id', 'intervention_id'], 'intervention_checklist_items_org_intervention_foreign')->references(['organization_id', 'id'])->on('interventions');
        });

        Schema::table('interventions', function (Blueprint $table): void {
            $table->uuid('equipment_id')->nullable();
            $table->uuid('maintenance_plan_id')->nullable();
            $table->date('started_on')->nullable();

            $table->index(['organization_id', 'equipment_id'], 'interventions_org_equipment_index');
            $table->index(['organization_id', 'maintenance_plan_id'], 'interventions_org_plan_index');
        });

        Checks::add('equipment', 'category', Checks::enum('category', EquipmentCategory::class));
        Checks::add('equipment', 'status', Checks::enum('status', EquipmentStatus::class));
        Checks::add('maintenance_plans', 'frequency', Checks::enum('frequency', PlanFrequency::class));
        Checks::add('maintenance_plans', 'priority', Checks::enum('priority', Priority::class));
        Checks::add('maintenance_plans', 'estimated_minutes', 'estimated_minutes IS NULL OR estimated_minutes BETWEEN 1 AND 1440');
    }

    public function down(): void
    {
        Schema::table('interventions', function (Blueprint $table): void {
            $table->dropIndex('interventions_org_equipment_index');
            $table->dropIndex('interventions_org_plan_index');
            $table->dropColumn(['equipment_id', 'maintenance_plan_id', 'started_on']);
        });

        Schema::dropIfExists('intervention_checklist_items');
        Schema::dropIfExists('maintenance_plan_items');
        Schema::dropIfExists('maintenance_plans');
        Schema::dropIfExists('equipment');
        Schema::dropIfExists('maintenance_plan_sequences');
        Schema::dropIfExists('equipment_sequences');
    }
};
