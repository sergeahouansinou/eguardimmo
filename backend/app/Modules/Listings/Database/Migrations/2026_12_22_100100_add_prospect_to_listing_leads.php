<?php

declare(strict_types=1);

use App\Modules\Listings\Enums\LeadSource;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('listing_leads', function (Blueprint $table): void {
            $table->uuid('user_id')->nullable()->change();
            $table->string('prospect_name', 120)->nullable();
            $table->string('prospect_email', 190)->nullable();
            $table->string('prospect_phone', 30)->nullable();
            $table->string('source', 16)->nullable();
            $table->uuid('created_by')->nullable();
        });

        Checks::add('listing_leads', 'source', Checks::enum('source', LeadSource::class, nullable: true));
        Checks::add('listing_leads', 'requester', 'user_id IS NOT NULL OR prospect_name IS NOT NULL');
    }

    public function down(): void
    {
        if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement('ALTER TABLE listing_leads DROP CONSTRAINT listing_leads_source_check');
            DB::statement('ALTER TABLE listing_leads DROP CONSTRAINT listing_leads_requester_check');
        }

        Schema::table('listing_leads', function (Blueprint $table): void {
            $table->dropColumn(['prospect_name', 'prospect_email', 'prospect_phone', 'source', 'created_by']);
            $table->uuid('user_id')->nullable(false)->change();
        });
    }
};
