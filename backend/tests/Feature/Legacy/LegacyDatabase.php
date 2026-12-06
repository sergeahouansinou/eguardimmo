<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use Closure;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Ancienne base d'essai en mémoire : uniquement les colonnes lues par la reprise, données inventées.
 */
final class LegacyDatabase
{
    public static function connect(): void
    {
        config()->set('database.connections.legacy', ['driver' => 'sqlite', 'database' => ':memory:', 'prefix' => '']);
        DB::purge('legacy');
    }

    /**
     * @param  Closure(Blueprint): void  $colonnes
     */
    public static function table(string $nom, Closure $colonnes): void
    {
        Schema::connection('legacy')->create($nom, $colonnes);
    }

    /**
     * @param  array<string, mixed>  $ligne
     */
    public static function insert(string $table, array $ligne): void
    {
        DB::connection('legacy')->table($table)->insert($ligne);
    }

    public static function users(): void
    {
        self::table('users', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->boolean('is_platform_admin')->default(false);
            $table->string('lastname')->default('');
            $table->string('firstname')->default('');
            $table->string('telephone')->nullable();
            $table->string('email')->nullable();
            $table->string('type')->default('0');
            $table->boolean('is_activated')->default(true);
            $table->string('status')->default('unverified');
            $table->string('password')->nullable();
            $table->string('lang')->default('fr');
            $table->timestamp('auth_code_used_at')->nullable();
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
            $table->timestamp('deleted_at')->nullable();
        });
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function user(int $id, array $valeurs = []): void
    {
        self::insert('users', [
            'id' => $id,
            'firstname' => 'Awa',
            'lastname' => 'Essai',
            'email' => "compte{$id}@exemple.test",
            'password' => password_hash('ancien-mot-de-passe', PASSWORD_BCRYPT, ['cost' => 10]),
            'created_at' => '2024-03-05 10:00:00',
            'updated_at' => '2024-04-01 08:00:00',
            ...$valeurs,
        ]);
    }
}
