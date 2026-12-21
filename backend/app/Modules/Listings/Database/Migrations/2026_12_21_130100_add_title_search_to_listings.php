<?php

declare(strict_types=1);

use App\Modules\Listings\Support\SearchText;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('listings', function (Blueprint $table): void {
            $table->string('title_search', 255)->nullable();
        });

        DB::table('listings')->whereNotNull('title')->orderBy('id')->each(function (object $annonce): void {
            DB::table('listings')->where('id', $annonce->id)->update(['title_search' => SearchText::forColumn((string) $annonce->title)]);
        });
    }

    public function down(): void
    {
        Schema::table('listings', function (Blueprint $table): void {
            $table->dropColumn('title_search');
        });
    }
};
