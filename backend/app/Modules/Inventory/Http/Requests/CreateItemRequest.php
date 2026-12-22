<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Requests;

use App\Modules\Inventory\Data\NewItemData;
use App\Modules\Inventory\Enums\ItemCategory;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\ItemFields;
use App\Shared\Http\LowercasesUuids;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;

final class CreateItemRequest extends FormRequest
{
    use LowercasesUuids;

    /**
     * @return list<string>
     */
    protected function uuidFields(): array
    {
        return ['supplier_id', 'property_id', 'unit_id'];
    }

    public function authorize(): bool
    {
        return Gate::allows('create', InventoryItem::class);
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:120'],
            'category' => ['required', ItemFields::category()],
            'unit' => ['required', 'string', 'max:40'],
            'quantity' => ['nullable', ...ItemFields::quantity()],
            ...ItemFields::common($this->filled('min_quantity')),
        ];
    }

    public function toData(): NewItemData
    {
        return new NewItemData(
            name: (string) $this->validated('name'),
            category: ItemCategory::from((string) $this->validated('category')),
            unit: (string) $this->validated('unit'),
            quantity: $this->integer('quantity'),
            minQuantity: $this->integer('min_quantity'),
            maxQuantity: $this->filled('max_quantity') ? $this->integer('max_quantity') : null,
            unitCostMinor: $this->integer('unit_cost_minor'),
            supplierId: $this->filled('supplier_id') ? (string) $this->validated('supplier_id') : null,
            propertyId: $this->filled('property_id') ? (string) $this->validated('property_id') : null,
            unitId: $this->filled('unit_id') ? (string) $this->validated('unit_id') : null,
            location: $this->filled('location') ? (string) $this->validated('location') : null,
            barcode: $this->filled('barcode') ? (string) $this->validated('barcode') : null,
            notes: $this->filled('notes') ? (string) $this->validated('notes') : null,
        );
    }
}
