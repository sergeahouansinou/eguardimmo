<?php

declare(strict_types=1);

use App\Modules\Documents\Enums\LibraryKind;
use App\Shared\Database\Checks;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('library_documents', function (Blueprint $table): void {
            $table->string('description', 1000)->nullable()->after('kind');
        });

        if (in_array(DB::getDriverName(), ['mysql', 'mariadb'], true)) {
            DB::statement('ALTER TABLE library_documents DROP CHECK library_documents_kind_check');
            Checks::add('library_documents', 'kind', Checks::enum('kind', LibraryKind::class));
        }
    }

    public function down(): void
    {
        // Le contrôle élargi reste en place : une pièce d'une nouvelle catégorie peut déjà exister.
        Schema::table('library_documents', function (Blueprint $table): void {
            $table->dropColumn('description');
        });
    }
};
