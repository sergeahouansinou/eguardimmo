<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\ApplicationFileRole;
use App\Modules\Organizations\Enums\ApplicationSector;
use App\Modules\Organizations\Enums\ApplicationStatus;
use App\Modules\Organizations\Enums\OrganizationKind;
use App\Modules\Organizations\Enums\VatRegime;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_applications', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('user_id')->constrained('users');
            $table->string('status', 16)->default(ApplicationStatus::Pending->value);
            $table->string('kind', 16);
            $table->string('first_name', 60);
            $table->string('last_name', 60);
            $table->string('name', 160);
            $table->string('email', 120);
            $table->string('sector', 24);
            $table->string('sector_other', 120)->nullable();
            $table->char('country', 2);
            $table->char('siren', 9);
            $table->char('siret', 14)->nullable();
            $table->string('phone', 16);
            $table->string('address_line1', 200);
            $table->string('postal_code', 12);
            $table->string('city', 120);
            $table->string('professional_card_number', 60)->nullable();
            $table->string('vat_regime', 16);
            $table->dateTime('accepted_terms_at', 6);
            $table->dateTime('submitted_at', 6);
            $table->dateTime('reviewed_at', 6)->nullable();
            $table->json('issues')->nullable();
            $table->foreignUuid('organization_id')->nullable()->constrained('organizations');
            $table->dateTime('trial_ends_at', 6)->nullable();
            $table->datetimes(6);

            $table->index(['user_id', 'status']);
        });

        Checks::add('organization_applications', 'status', Checks::enum('status', ApplicationStatus::class));
        Checks::add('organization_applications', 'kind', Checks::enum('kind', OrganizationKind::class));
        Checks::add('organization_applications', 'sector', Checks::enum('sector', ApplicationSector::class));
        Checks::add('organization_applications', 'vat_regime', Checks::enum('vat_regime', VatRegime::class));
        Checks::add('organization_applications', 'country', Checks::uppercase('country', 2));
        Checks::add('organization_applications', 'siren', "REGEXP_LIKE(siren, '^[0-9]{9}$')");
        Checks::add('organization_applications', 'siret', "siret IS NULL OR REGEXP_LIKE(siret, '^[0-9]{14}$')");

        Schema::create('organization_application_files', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('application_id')->constrained('organization_applications')->cascadeOnDelete();
            $table->string('role', 24);
            $table->string('path', 120);
            $table->string('original_name', 200);
            $table->string('mime_type', 32);
            $table->unsignedInteger('size_bytes');
            $table->char('sha256', 64);
            $table->datetimes(6);

            $table->unique(['application_id', 'role']);
        });

        Checks::add('organization_application_files', 'role', Checks::enum('role', ApplicationFileRole::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_application_files');
        Schema::dropIfExists('organization_applications');
    }
};
