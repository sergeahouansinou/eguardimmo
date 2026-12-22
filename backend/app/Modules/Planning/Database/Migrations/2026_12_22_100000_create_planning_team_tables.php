<?php

declare(strict_types=1);

use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Enums\ServiceType;
use App\Modules\Planning\Enums\UnavailabilityType;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('planning_service_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->unsignedInteger('last_value');

            $table->primary('organization_id');
        });

        Schema::create('planning_services', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->unsignedInteger('number');
            $table->string('name', 120);
            $table->string('type', 12);
            $table->string('status', 12)->default(ServiceStatus::Draft->value);
            $table->string('start_time', 5);
            $table->string('end_time', 5);
            $table->string('color', 7);
            $table->json('recurrence_days')->nullable();
            $table->string('description', 1000)->nullable();
            $table->uuid('created_by_user_id');
            $table->dateTime('published_at', 6)->nullable();
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->unique(['organization_id', 'id'], 'planning_services_org_id_unique');
            $table->unique(['organization_id', 'number'], 'planning_services_org_number_unique');
            $table->index(['organization_id', 'status'], 'planning_services_org_status_idx');
        });

        Schema::create('planning_assignments', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('service_id');
            $table->uuid('user_id');
            $table->date('on_date');
            $table->string('notes', 500)->nullable();
            $table->uuid('assigned_by_user_id');
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->unique(['organization_id', 'id'], 'planning_assignments_org_id_unique');
            $table->index(['organization_id', 'on_date'], 'planning_assignments_org_date_idx');
            $table->index(['organization_id', 'user_id', 'on_date'], 'planning_assignments_org_user_idx');
            $table->index(['organization_id', 'service_id'], 'planning_assignments_org_service_idx');
            $table->foreign(['organization_id', 'service_id'], 'planning_assignments_service_fk')->references(['organization_id', 'id'])->on('planning_services');
        });

        Schema::create('planning_unavailabilities', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('user_id');
            $table->string('type', 12);
            $table->date('start_on');
            $table->date('end_on');
            $table->string('reason', 500)->nullable();
            $table->dateTime('approved_at', 6)->nullable();
            $table->uuid('approved_by_user_id')->nullable();
            $table->uuid('created_by_user_id');
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->unique(['organization_id', 'id'], 'planning_unavailabilities_org_id_unique');
            $table->index(['organization_id', 'start_on', 'id'], 'planning_unavailabilities_org_start_idx');
            $table->index(['organization_id', 'user_id', 'start_on'], 'planning_unavailabilities_org_user_idx');
        });

        Checks::add('planning_services', 'type', Checks::enum('type', ServiceType::class));
        Checks::add('planning_services', 'status', Checks::enum('status', ServiceStatus::class));
        Checks::add('planning_services', 'times', "REGEXP_LIKE(start_time, '^([01][0-9]|2[0-3]):[0-5][0-9]$') AND REGEXP_LIKE(end_time, '^([01][0-9]|2[0-3]):[0-5][0-9]$') AND start_time <> end_time");
        Checks::add('planning_services', 'color', "REGEXP_LIKE(color, '^#[0-9A-Fa-f]{6}$')");
        Checks::add('planning_unavailabilities', 'type', Checks::enum('type', UnavailabilityType::class));
        Checks::add('planning_unavailabilities', 'period', 'end_on >= start_on');
        Checks::add('planning_unavailabilities', 'approval', '(approved_at IS NULL) = (approved_by_user_id IS NULL)');
    }

    public function down(): void
    {
        Schema::dropIfExists('planning_unavailabilities');
        Schema::dropIfExists('planning_assignments');
        Schema::dropIfExists('planning_services');
        Schema::dropIfExists('planning_service_sequences');
    }
};
