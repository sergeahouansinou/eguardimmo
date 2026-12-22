<?php

declare(strict_types=1);

use App\Modules\Inventory\Enums\ItemCategory;
use App\Modules\Inventory\Enums\MovementKind;
use App\Shared\Database\Checks;
use App\Shared\Database\RowGuards;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    private const array COLONNES_MOUVEMENT = [
        'id', 'organization_id', 'item_id', 'kind', 'quantity', 'quantity_before', 'quantity_after', 'reason', 'notes', 'property_id', 'actor_user_id', 'created_at',
    ];

    public function up(): void
    {
        Schema::create('inventory_items', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->string('reference', 16);
            $table->string('name', 120);
            $table->string('category', 16);
            $table->string('unit', 40);
            $table->unsignedInteger('quantity')->default(0);
            $table->unsignedInteger('min_quantity')->default(0);
            $table->unsignedInteger('max_quantity')->nullable();
            $table->unsignedBigInteger('unit_cost_minor')->default(0);
            $table->char('currency', 3);
            $table->uuid('supplier_party_id')->nullable();
            $table->uuid('property_id')->nullable();
            $table->uuid('unit_id')->nullable();
            $table->string('location', 120)->nullable();
            $table->string('barcode', 64)->nullable();
            $table->string('notes', 1000)->nullable();
            $table->boolean('active')->default(true);
            $table->dateTime('last_restock_at', 6)->nullable();
            $table->uuid('created_by_user_id');
            $table->datetimes(6);

            $table->unique(['organization_id', 'id'], 'inventory_items_org_id_unique');
            $table->unique(['organization_id', 'reference'], 'inventory_items_org_reference_unique');
            $table->index(['organization_id', 'active', 'name'], 'inventory_items_org_active_name_idx');
            $table->index(['organization_id', 'category'], 'inventory_items_org_category_idx');
        });

        Schema::create('inventory_movements', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('organization_id')->constrained('organizations');
            $table->uuid('item_id');
            $table->string('kind', 12);
            $table->integer('quantity');
            $table->unsignedInteger('quantity_before');
            $table->unsignedInteger('quantity_after');
            $table->string('reason', 160)->nullable();
            $table->string('notes', 1000)->nullable();
            $table->uuid('property_id')->nullable();
            $table->uuid('actor_user_id');
            $table->dateTime('created_at', 6);

            $table->foreign(['organization_id', 'item_id'], 'inventory_movements_item_fk')->references(['organization_id', 'id'])->on('inventory_items');
            $table->index(['organization_id', 'item_id', 'created_at'], 'inventory_movements_org_item_created_idx');
            $table->index(['organization_id', 'kind', 'created_at'], 'inventory_movements_org_kind_created_idx');
            $table->index(['organization_id', 'created_at'], 'inventory_movements_org_created_idx');
        });

        Schema::create('inventory_item_sequences', function (Blueprint $table): void {
            $table->foreignUuid('organization_id')->primary()->constrained('organizations');
            $table->unsignedBigInteger('last_value');
        });

        Checks::add('inventory_items', 'category', Checks::enum('category', ItemCategory::class));
        Checks::add('inventory_items', 'thresholds', 'max_quantity IS NULL OR max_quantity >= min_quantity');
        Checks::add('inventory_movements', 'kind', Checks::enum('kind', MovementKind::class));
        Checks::add('inventory_movements', 'balance', 'CAST(quantity_before AS SIGNED) + quantity = quantity_after');

        RowGuards::install(RowGuards::frozenExcept('inventory_movements', self::COLONNES_MOUVEMENT, []));
    }

    public function down(): void
    {
        Schema::dropIfExists('inventory_item_sequences');
        Schema::dropIfExists('inventory_movements');
        Schema::dropIfExists('inventory_items');
    }
};
