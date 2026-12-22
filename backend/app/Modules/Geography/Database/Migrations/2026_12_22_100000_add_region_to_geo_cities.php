<?php

declare(strict_types=1);

use App\Modules\Geography\Support\FrenchDepartments;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('geo_cities', function (Blueprint $table): void {
            $table->string('region', 80)->nullable()->after('postal_code');
        });

        $france = DB::table('geo_countries')->where('code', 'FR')->value('id');

        if ($france === null) {
            return;
        }

        foreach (DB::table('geo_cities')->where('country_id', $france)->get(['id', 'postal_code']) as $ville) {
            DB::table('geo_cities')->where('id', $ville->id)->update(['region' => FrenchDepartments::nameOfPostalCode((string) $ville->postal_code)]);
        }
    }

    public function down(): void
    {
        Schema::table('geo_cities', function (Blueprint $table): void {
            $table->dropColumn('region');
        });
    }
};
