<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Requests;

use App\Modules\Inventory\Data\ItemChangesData;
use App\Modules\Inventory\Models\InventoryItem;
use App\Modules\Inventory\Support\ItemFields;
use App\Shared\Http\LowercasesUuids;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;

final class UpdateItemRequest extends FormRequest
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
        $communes = ItemFields::common($this->filled('min_quantity'));

        return [
            'name' => ['sometimes', 'required', 'string', 'max:120'],
            'category' => ['sometimes', 'required', ItemFields::category()],
            'unit' => ['sometimes', 'required', 'string', 'max:40'],
            'active' => ['sometimes', 'required', 'boolean'],
            ...$communes,
            'min_quantity' => ['sometimes', 'required', ...ItemFields::quantity()],
            'unit_cost_minor' => ['sometimes', 'required', 'integer', 'min:0', 'max:'.ItemFields::COUT_MAXIMUM],
        ];
    }

    public function toData(): ItemChangesData
    {
        /** @var array<string, mixed> $champs */
        $champs = $this->validated();

        return new ItemChangesData($champs);
    }
}
