<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportStatus;
use App\Modules\Listings\Enums\ReportTarget;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('listing_reports', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('listing_id')->constrained('listings');
            $table->uuid('user_id');
            $table->string('target', 12);
            $table->string('reason', 24);
            $table->text('details')->nullable();
            $table->string('status', 12)->default(ReportStatus::Open->value);
            $table->datetimes(6);

            $table->unique(['listing_id', 'user_id', 'target'], 'listing_reports_listing_user_target_unique');
            $table->index(['status', 'created_at'], 'listing_reports_status_idx');
            $table->index(['user_id', 'created_at'], 'listing_reports_user_idx');
        });

        Checks::add('listing_reports', 'target', Checks::enum('target', ReportTarget::class));
        Checks::add('listing_reports', 'reason', Checks::enum('reason', ReportReason::class));
        Checks::add('listing_reports', 'status', Checks::enum('status', ReportStatus::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('listing_reports');
    }
};
