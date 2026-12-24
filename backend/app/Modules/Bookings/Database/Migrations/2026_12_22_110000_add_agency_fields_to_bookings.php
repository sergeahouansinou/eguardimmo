<?php

declare(strict_types=1);

use App\Modules\Bookings\Enums\BookingSource;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('bookings', function (Blueprint $table): void {
            $table->string('source', 10)->default(BookingSource::Traveler->value);
            $table->unsignedSmallInteger('service_fee_basis_points')->nullable();
            $table->string('guest_first_name', 60)->nullable();
            $table->string('guest_last_name', 60)->nullable();
            $table->string('guest_email', 254)->nullable();
            $table->string('guest_phone', 30)->nullable();
            $table->string('guest_notes', 500)->nullable();
        });

        Checks::add('bookings', 'source', Checks::enum('source', BookingSource::class));
    }

    public function down(): void
    {
        if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement('ALTER TABLE bookings DROP CHECK bookings_source_check');
        }

        Schema::table('bookings', function (Blueprint $table): void {
            $table->dropColumn(['source', 'service_fee_basis_points', 'guest_first_name', 'guest_last_name', 'guest_email', 'guest_phone', 'guest_notes']);
        });
    }
};
