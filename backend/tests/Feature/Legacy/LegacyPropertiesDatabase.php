<?php

declare(strict_types=1);

namespace Tests\Feature\Legacy;

use Illuminate\Database\Schema\Blueprint;

final class LegacyPropertiesDatabase
{
    private const array TYPES = [
        1 => ['Appartement', 'Apartment'],
        2 => ['Studio', 'Studio'],
        3 => ['Boutique', 'Shop'],
        4 => ['Villa', 'Villa'],
        5 => ['Maison', 'House'],
        6 => ['Terrain', 'Land'],
        7 => ['Loft', 'Loft'],
        8 => ['Immeuble', 'Building'],
        9 => ['Restaurant', 'Restaurant'],
        10 => ['Hôtel', 'Hotel'],
        11 => ['Maison individuelle', 'Detached house'],
        12 => ['Péniche', 'Houseboat'],
    ];

    public static function tables(): void
    {
        LegacyDatabase::table('type_immovables', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('libelle');
        });
        LegacyDatabase::table('announces', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('title')->nullable();
            $table->string('reference')->default('');
            $table->double('superficie')->default(0);
            $table->integer('room_number')->default(0);
            $table->integer('stage_number')->default(0);
            $table->integer('bathroom_number')->default(0);
            $table->integer('bedroom_number')->default(0);
            $table->date('building_date')->nullable();
            $table->boolean('have_terrace')->default(false);
            $table->string('cadastral_reference')->nullable();
            $table->text('description')->nullable();
            foreach (['price', 'charges', 'security_deposit'] as $colonne) {
                $table->double($colonne)->default(0);
            }
            foreach (['cookroom_number', 'living_room_number', 'toilet_number'] as $colonne) {
                $table->integer($colonne)->default(0);
            }
            $table->unsignedBigInteger('agency_id');
            $table->unsignedBigInteger('owner_user_id')->nullable();
            $table->unsignedBigInteger('address_id')->nullable();
            $table->unsignedBigInteger('type_immovable_id');
            $table->timestamp('deleted_at')->nullable();
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
        });
        LegacyDatabase::table('announce_units', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('reference')->default('');
            $table->string('name')->default('');
            $table->double('superficie')->default(0);
            $table->string('unit_kind')->default('whole');
            $table->integer('room_number')->default(0);
            $table->integer('bathroom_number')->default(0);
            $table->integer('bedroom_number')->default(0);
            $table->unsignedBigInteger('announce_id');
            $table->timestamp('created_at')->nullable();
            $table->timestamp('updated_at')->nullable();
            $table->timestamp('deleted_at')->nullable();
        });
        LegacyDatabase::table('announce_images', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            $table->string('image')->nullable();
            $table->unsignedBigInteger('announce_id');
        });
        LegacyDatabase::table('addresses', function (Blueprint $table): void {
            $table->unsignedBigInteger('id')->primary();
            foreach (['name', 'street', 'iso_country_code', 'postal_code', 'administrative_area', 'sub_administrative_area', 'locality', 'thoroughfare', 'sub_thoroughfare'] as $colonne) {
                $table->string($colonne)->nullable();
            }
            $table->decimal('lat', 10, 7)->nullable();
            $table->decimal('lng', 10, 7)->nullable();
        });

        foreach (self::TYPES as $id => [$francais, $anglais]) {
            LegacyDatabase::insert('type_immovables', ['id' => $id, 'libelle' => json_encode(['fr' => $francais, 'en' => $anglais], JSON_THROW_ON_ERROR)]);
        }
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function announce(int $id, int $type = 1, array $valeurs = []): void
    {
        LegacyDatabase::insert('announces', [
            'id' => $id,
            'title' => "Résidence essai {$id}",
            'reference' => "ANN-{$id}",
            'agency_id' => 10,
            'type_immovable_id' => $type,
            'created_at' => '2024-05-06 08:00:00',
            'updated_at' => '2024-05-07 09:00:00',
            ...$valeurs,
        ]);
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function unit(int $id, int $annonce, array $valeurs = []): void
    {
        LegacyDatabase::insert('announce_units', [
            'id' => $id,
            'announce_id' => $annonce,
            'reference' => "AUTO-U-{$annonce}-{$id}",
            'name' => 'Logement entier',
            'created_at' => '2024-05-08 10:00:00',
            'updated_at' => '2024-05-09 11:00:00',
            ...$valeurs,
        ]);
    }

    /**
     * @param  array<string, mixed>  $valeurs
     */
    public static function address(int $id, array $valeurs = []): void
    {
        LegacyDatabase::insert('addresses', ['id' => $id, ...$valeurs]);
    }
}
