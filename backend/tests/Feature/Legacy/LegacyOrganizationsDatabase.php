<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

final class LegacyOrganizationsDatabase
{
    public static function tables(): void
    {
        LegacyDatabase::table('countries', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('iso')->nullable();
        });
        LegacyDatabase::table('agencies', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('name')->default('');
            $table->string('kind');
            $table->unsignedBigInteger('country_id')->nullable();
            $table->unsignedBigInteger('created_by')->nullable();
            $table->unsignedBigInteger('owner_id')->nullable();
            $table->boolean('is_suspended')->default(false);
            $table->timestamp('suspended_at')->nullable();
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
        });
        LegacyDatabase::table('collaborators', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->boolean('is_active')->default(true);
            $table->unsignedBigInteger('user_id');
            $table->unsignedBigInteger('agency_id');
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
            $table->timestamp('deleted_at')->nullable();
        });
        LegacyDatabase::table('roles', function (Blueprint $table): void {
            $table->increments('id');
            $table->string('libelle');
            $table->unsignedBigInteger('agency_id')->nullable();
        });
        LegacyDatabase::table('collaborator_role', function (Blueprint $table): void {
            $table->increments('id');
            $table->unsignedBigInteger('role_id');
            $table->unsignedBigInteger('collaborator_id');
        });
    }

    public static function country(int $id, string $iso): void
    {
        LegacyDatabase::insert('countries', ['id' => $id, 'iso' => $iso]);
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function agency(int $id, array $valeurs = []): void
    {
        LegacyDatabase::insert('agencies', [
            'id' => $id,
            'name' => "Agence essai {$id}",
            'kind' => 'company',
            'country_id' => 1,
            'created_by' => 1,
            'owner_id' => 1,
            'created_at' => '2024-03-10 09:00:00',
            'updated_at' => '2024-05-02 11:00:00',
            ...$valeurs,
        ]);
    }

    /**
     * @param  list<string>  $roles
     * @param  array<string, mixed>  $valeurs
     */
    public static function collaborator(int $id, int $agence, int $compte, array $roles = [], array $valeurs = []): void
    {
        LegacyDatabase::insert('collaborators', [
            'id' => $id,
            'agency_id' => $agence,
            'user_id' => $compte,
            'created_at' => '2024-03-11 09:00:00',
            'updated_at' => '2024-06-01 12:00:00',
            ...$valeurs,
        ]);

        foreach ($roles as $libelle) {
            $role = DB::connection('legacy')->table('roles')->insertGetId(['libelle' => $libelle, 'agency_id' => $agence]);
            LegacyDatabase::insert('collaborator_role', ['role_id' => $role, 'collaborator_id' => $id]);
        }
    }

    /**
     * Dernier rapport de reprise écrit.
     *
     * @return array{counts: array<string, array<string, int>>, rejections: array<string, array<string, list<string>>>, anomalies: array<string, array<string, list<string>>>}
     */
    public static function report(): array
    {
        $fichiers = Storage::disk('local')->allFiles('legacy-reports');
        sort($fichiers);

        return json_decode((string) Storage::disk('local')->get((string) end($fichiers)), true, flags: JSON_THROW_ON_ERROR);
    }
}
