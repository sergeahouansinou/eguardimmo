<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('agency_reports', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('agency_organization_id')->constrained('organizations');
            $table->uuid('user_id');
            $table->string('reason', 24);
            $table->text('details')->nullable();
            $table->string('status', 12)->default(ReportStatus::Open->value);
            $table->datetimes(6);

            $table->unique(['agency_organization_id', 'user_id'], 'agency_reports_agency_user_unique');
            $table->index(['status', 'created_at'], 'agency_reports_status_idx');
            $table->index(['user_id', 'created_at'], 'agency_reports_user_idx');
        });

        Checks::add('agency_reports', 'reason', Checks::enum('reason', ReportReason::class));
        Checks::add('agency_reports', 'status', Checks::enum('status', ReportStatus::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('agency_reports');
    }
};
