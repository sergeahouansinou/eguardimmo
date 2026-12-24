<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Requests;

use App\Modules\Incidents\Data\IncidentFilters;
use App\Modules\Incidents\Enums\IncidentPriority;
use App\Modules\Incidents\Enums\IncidentStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListIncidentsRequest extends FormRequest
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
            'status' => ['nullable', Rule::enum(IncidentStatus::class)],
            'priority' => ['nullable', Rule::enum(IncidentPriority::class)],
            'unit_id' => ['nullable', 'uuid'],
            'search' => ['nullable', 'string', 'max:80'],
        ];
    }

    public function filters(): IncidentFilters
    {
        $recherche = $this->filled('search') ? trim((string) $this->validated('search')) : '';

        return new IncidentFilters(
            status: $this->filled('status') ? IncidentStatus::from((string) $this->validated('status')) : null,
            priority: $this->filled('priority') ? IncidentPriority::from((string) $this->validated('priority')) : null,
            unitId: $this->filled('unit_id') ? (string) $this->validated('unit_id') : null,
            search: $recherche === '' ? null : $recherche,
            perPage: $this->perPage(),
        );
    }
}
