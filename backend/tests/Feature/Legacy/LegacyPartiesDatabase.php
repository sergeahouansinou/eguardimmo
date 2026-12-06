<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

final class LegacyPartiesDatabase
{
    public static function tables(): void
    {
        Schema::connection('legacy')->table('users', function (Blueprint $table): void {
            $table->string('address')->nullable();
        });
        LegacyDatabase::table('tenants', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->boolean('is_active')->default(true);
            $table->boolean('tenant_is_company')->default(false);
            $table->string('ifu')->nullable();
            $table->unsignedBigInteger('user_id');
            $table->unsignedBigInteger('agency_id');
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
            $table->timestamp('deleted_at')->nullable();
        });
        LegacyDatabase::table('user_announce', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('garant_firstname')->nullable();
            $table->string('garant_lastname')->nullable();
            $table->string('garant_address')->nullable();
        });
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function tenant(int $id, int $compte, int $agence = 10, array $valeurs = []): void
    {
        LegacyDatabase::insert('tenants', [
            'id' => $id,
            'user_id' => $compte,
            'agency_id' => $agence,
            'created_at' => '2024-04-02 14:00:00',
            'updated_at' => '2024-04-03 15:00:00',
            ...$valeurs,
        ]);
    }
}
