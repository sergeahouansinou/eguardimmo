<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\PlanFilters;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;

final class ListPlansRequest extends FormRequest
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
            'active' => ['nullable', 'boolean'],
            'equipment_id' => ['nullable', 'uuid'],
            'search' => ['nullable', 'string', 'max:80'],
        ];
    }

    public function filters(): PlanFilters
    {
        return new PlanFilters(
            $this->filled('active') ? $this->boolean('active') : null,
            $this->filled('equipment_id') ? (string) $this->validated('equipment_id') : null,
            $this->filled('search') ? trim((string) $this->validated('search')) : null,
            $this->filled('cursor') ? (string) $this->validated('cursor') : null,
            $this->perPage(),
        );
    }
}
