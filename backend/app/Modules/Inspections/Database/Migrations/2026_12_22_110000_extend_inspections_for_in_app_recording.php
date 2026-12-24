<?php

declare(strict_types=1);

use App\Modules\Inspections\Enums\CatalogKind;
use App\Modules\Inspections\Enums\ElementCondition;
use App\Shared\Database\Checks;
use App\Shared\Database\RowGuards;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const COLONNES_ELEMENTS = ['id', 'organization_id', 'inspection_id', 'zone', 'type', 'condition', 'comment', 'meter_reading', 'position', 'client_id', 'created_at', 'updated_at'];

    private const COLONNES_PHOTOS = ['id', 'organization_id', 'element_id', 'stored_file_id', 'position', 'created_at'];

    public function up(): void
    {
        Schema::create('inspection_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->primary()->constrained('organizations');
            $table->unsignedInteger('last_value');
        });

        Schema::table('inspections', function (Blueprint $table): void {
            $table->string('reference', 20)->nullable();
            $table->text('notes')->nullable();
            $table->text('client_details')->nullable();
            $table->uuid('identity_file_id')->nullable();
            $table->dateTime('closed_at', 6)->nullable();
            $table->uuid('stored_file_id')->nullable()->change();
        });

        $this->numeroterLesEtatsExistants();

        Schema::table('inspections', function (Blueprint $table): void {
            $table->string('reference', 20)->change();
            $table->unique(['organization_id', 'reference'], 'inspections_reference_unique');
        });

        Schema::create('inspection_elements', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('inspection_id');
            $table->string('zone', 80);
            $table->string('type', 80);
            $table->string('condition', 8);
            $table->text('comment')->nullable();
            $table->decimal('meter_reading', 14, 3)->nullable();
            $table->unsignedSmallInteger('position');
            $table->uuid('client_id');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['inspection_id', 'client_id'], 'inspection_elements_client_unique');
            $table->unique(['inspection_id', 'position'], 'inspection_elements_position_unique');
            $table->foreign(['organization_id', 'inspection_id'], 'inspection_elements_inspection_fk')->references(['organization_id', 'id'])->on('inspections');
        });

        Checks::add('inspection_elements', 'condition', Checks::enum('`condition`', ElementCondition::class));

        Schema::create('inspection_element_photos', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('element_id');
            $table->uuid('stored_file_id');
            $table->unsignedTinyInteger('position');
            $table->dateTime('created_at', 6);

            $table->unique(['element_id', 'position'], 'inspection_element_photos_position_unique');
            $table->foreign(['organization_id', 'element_id'], 'inspection_element_photos_element_fk')->references(['organization_id', 'id'])->on('inspection_elements');
        });

        Schema::create('inspection_catalog_entries', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('kind', 4);
            $table->string('name', 80);
            $table->string('name_key', 80);
            $table->smallInteger('floor')->nullable();
            $table->datetimes(6);

            $table->unique(['organization_id', 'id']);
            $table->unique(['organization_id', 'kind', 'name_key'], 'inspection_catalog_name_unique');
        });

        Checks::add('inspection_catalog_entries', 'kind', Checks::enum('kind', CatalogKind::class));
        Checks::add('inspection_catalog_entries', 'floor', '(`floor` IS NULL OR `floor` BETWEEN -5 AND 60)');

        RowGuards::install([
            ...RowGuards::frozenExcept('inspection_elements', self::COLONNES_ELEMENTS, []),
            ...RowGuards::frozenExcept('inspection_element_photos', self::COLONNES_PHOTOS, []),
        ]);
    }

    /**
     * Les états existants reçoivent leur référence dans l'ordre de création, par organisation, et la séquence repart du dernier numéro.
     */
    private function numeroterLesEtatsExistants(): void
    {
        $derniers = [];

        foreach (DB::table('inspections')->orderBy('organization_id')->orderBy('created_at')->orderBy('id')->get(['id', 'organization_id']) as $ligne) {
            $organisation = (string) $ligne->organization_id;
            $derniers[$organisation] = ($derniers[$organisation] ?? 0) + 1;
            DB::table('inspections')->where('id', $ligne->id)->update(['reference' => sprintf('INS-%06d', $derniers[$organisation])]);
        }

        foreach ($derniers as $organisation => $valeur) {
            DB::table('inspection_sequences')->insert(['organization_id' => $organisation, 'last_value' => $valeur]);
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('inspection_catalog_entries');
        Schema::dropIfExists('inspection_element_photos');
        Schema::dropIfExists('inspection_elements');

        Schema::table('inspections', function (Blueprint $table): void {
            $table->dropUnique('inspections_reference_unique');
            $table->dropColumn(['reference', 'notes', 'client_details', 'identity_file_id', 'closed_at']);
        });

        Schema::dropIfExists('inspection_sequences');
    }
};
