<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Requests;

use App\Modules\Inventory\Actions\RecordMovement;
use App\Modules\Inventory\Data\NewMovementData;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryMovement;
use App\Shared\Http\LowercasesUuids;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

final class RecordMovementRequest extends FormRequest
{
    use LowercasesUuids;

    /**
     * @return list<string>
     */
    protected function uuidFields(): array
    {
        return ['item_id', 'property_id'];
    }

    public function authorize(): bool
    {
        return Gate::allows('create', InventoryMovement::class);
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'item_id' => ['required', 'uuid'],
            'kind' => ['required', Rule::enum(MovementKind::class)],
            'quantity' => ['required', 'integer', 'min:'.($this->input('kind') === MovementKind::Adjust->value ? 0 : 1), 'max:'.RecordMovement::STOCK_MAXIMUM],
            'property_id' => ['nullable', 'uuid'],
            'reason' => ['nullable', 'string', 'max:160'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function toData(): NewMovementData
    {
        return new NewMovementData(
            itemId: (string) $this->validated('item_id'),
            kind: MovementKind::from((string) $this->validated('kind')),
            quantity: $this->integer('quantity'),
            propertyId: $this->filled('property_id') ? (string) $this->validated('property_id') : null,
            reason: $this->filled('reason') ? (string) $this->validated('reason') : null,
            notes: $this->filled('notes') ? (string) $this->validated('notes') : null,
        );
    }
}
