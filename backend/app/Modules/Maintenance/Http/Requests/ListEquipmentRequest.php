<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\EquipmentFilters;
use App\Modules\Maintenance\Enums\EquipmentCategory;
use App\Modules\Maintenance\Enums\EquipmentStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListEquipmentRequest extends FormRequest
{
    use PaginatesWithCursor;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            ...$this->paginationRules(['id' => 'uuid']),
            'status' => ['nullable', Rule::enum(EquipmentStatus::class)],
            'category' => ['nullable', Rule::enum(EquipmentCategory::class)],
            'search' => ['nullable', 'string', 'max:80'],
        ];
    }

    public function filters(): EquipmentFilters
    {
        return new EquipmentFilters(
            $this->filled('status') ? EquipmentStatus::from((string) $this->validated('status')) : null,
            $this->filled('category') ? EquipmentCategory::from((string) $this->validated('category')) : null,
            $this->filled('search') ? trim((string) $this->validated('search')) : null,
            $this->filled('cursor') ? (string) $this->validated('cursor') : null,
            $this->perPage(),
        );
    }
}
