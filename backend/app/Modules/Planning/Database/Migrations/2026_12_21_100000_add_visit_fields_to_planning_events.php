<?php

declare(strict_types=1);

use App\Modules\Planning\Enums\VisitStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('planning_events', function (Blueprint $table): void {
            $table->unsignedSmallInteger('duration_minutes')->nullable();
            $table->string('visit_status', 12)->nullable();
            $table->text('visit_report')->nullable();
            $table->dateTime('visit_reported_at', 6)->nullable();
            $table->string('prospect_name', 120)->nullable();
            $table->string('prospect_phone', 30)->nullable();
            $table->string('prospect_email', 254)->nullable();
        });

        Checks::add('planning_events', 'visit_status', Checks::enum('visit_status', VisitStatus::class, nullable: true));
        Checks::add('planning_events', 'duration', 'duration_minutes IS NULL OR duration_minutes BETWEEN 5 AND 480');
    }

    public function down(): void
    {
        Schema::table('planning_events', function (Blueprint $table): void {
            $table->dropColumn(['duration_minutes', 'visit_status', 'visit_report', 'visit_reported_at', 'prospect_name', 'prospect_phone', 'prospect_email']);
        });
    }
};
