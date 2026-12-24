<?php

declare(strict_types=1);

namespace App\Modules\Inventory\Http\Requests;

use App\Modules\Inventory\Data\ItemFilters;
use App\Modules\Inventory\Enums\ItemCategory;
use App\Modules\Inventory\Models\InventoryItem;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Support\Facades\Gate;
use Illuminate\Validation\Rule;

final class ListItemsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return Gate::allows('viewAny', InventoryItem::class);
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'search' => ['nullable', 'string', 'max:100'],
            'category' => ['nullable', Rule::enum(ItemCategory::class)],
            'low' => ['nullable', 'boolean'],
            'active' => ['nullable', 'boolean'],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function filters(): ItemFilters
    {
        return new ItemFilters(
            search: $this->filled('search') ? trim((string) $this->validated('search')) : null,
            category: $this->filled('category') ? ItemCategory::from((string) $this->validated('category')) : null,
            low: $this->boolean('low'),
            active: $this->filled('active') ? $this->boolean('active') : null,
            page: $this->integer('page', 1),
            perPage: $this->integer('per_page', 25),
        );
    }
}
