<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Requests;

use App\Modules\Inventory\Data\MovementFilters;
use App\Modules\Inventory\Enums\MovementKind;
use App\Modules\Inventory\Models\InventoryMovement;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

final class ListMovementsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return Gate::allows('viewAny', InventoryMovement::class);
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'kind' => ['nullable', Rule::enum(MovementKind::class)],
            'item' => ['nullable', 'uuid'],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(?string $itemId = null): MovementFilters
    {
        return new MovementFilters(
            kind: $this->filled('kind') ? MovementKind::from((string) $this->validated('kind')) : null,
            itemId: $itemId ?? ($this->filled('item') ? (string) $this->validated('item') : null),
            page: $this->integer('page', 1),
            perPage: $this->integer('per_page', 25),
        );
    }
}
