<?php

declare(strict_types=1);

use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('incidents', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('unit_id');
            $table->uuid('property_id')->nullable();
            $table->uuid('lease_id')->nullable();
            $table->string('zone', 80);
            $table->string('element', 120);
            $table->string('condition', 8)->nullable();
            $table->string('condition_note', 500)->nullable();
            $table->uuid('inspection_id')->nullable();
            $table->uuid('inspection_element_id')->nullable();
            $table->string('priority', 6);
            $table->string('status', 12)->default(IncidentStatus::Pending->value);
            $table->text('description');
            $table->uuid('reported_by_user_id');
            $table->date('reported_on');
            $table->date('resolved_on')->nullable();
            $table->uuid('client_id')->nullable();
            $table->unsignedInteger('lock_version')->default(1);
            $table->datetimes(6);
            $table->softDeletes('deleted_at', 6);

            $table->unique(['organization_id', 'id'], 'incidents_org_id_unique');
            $table->unique(['organization_id', 'client_id'], 'incidents_org_client_unique');
            $table->index(['organization_id', 'status', 'reported_on', 'id'], 'incidents_org_status_reported_idx');
            $table->index(['organization_id', 'unit_id'], 'incidents_org_unit_idx');
        });

        Schema::create('incident_tasks', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('incident_id');
            $table->uuid('task_id');
            $table->dateTime('created_at', 6);

            $table->unique(['incident_id', 'task_id'], 'incident_tasks_incident_task_unique');
            $table->index(['organization_id', 'task_id'], 'incident_tasks_org_task_idx');
            $table->foreign(['organization_id', 'incident_id'], 'incident_tasks_incident_fk')->references(['organization_id', 'id'])->on('incidents');
        });

        // « condition » est un mot réservé MySQL, invisible sous SQLite.
        Checks::add('incidents', 'condition', Checks::enum('`condition`', IncidentCondition::class, true));
        Checks::add('incidents', 'priority', Checks::enum('priority', IncidentPriority::class));
        Checks::add('incidents', 'status', Checks::enum('status', IncidentStatus::class));
        Checks::add('incidents', 'resolved_on', "(status = 'resolved') = (resolved_on IS NOT NULL)");
    }

    public function down(): void
    {
        Schema::dropIfExists('incident_tasks');
        Schema::dropIfExists('incidents');
    }
};
