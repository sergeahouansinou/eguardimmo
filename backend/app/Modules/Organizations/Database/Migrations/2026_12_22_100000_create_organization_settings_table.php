<?php

declare(strict_types=1);

use App\Modules\Organizations\Enums\SettingsSection;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_settings', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('section', 24);
            $table->text('payload');
            $table->datetimes(6);

            $table->unique(['organization_id', 'section']);
        });

        Checks::add('organization_settings', 'section', Checks::enum('section', SettingsSection::class));
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_settings');
    }
};
