<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Http\Requests;

use App\Modules\Maintenance\Data\InterventionFilters;
use App\Modules\Maintenance\Enums\InterventionOrigin;
use App\Modules\Maintenance\Enums\InterventionStatus;
use App\Modules\Maintenance\Enums\InterventionTab;
use App\Modules\Maintenance\Enums\Priority;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListInterventionsRequest extends FormRequest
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
            'status' => ['nullable', Rule::enum(InterventionStatus::class)],
            'priority' => ['nullable', Rule::enum(Priority::class)],
            'unit_id' => ['nullable', 'uuid'],
            'supplier_party_id' => ['nullable', 'uuid'],
            'origin' => ['nullable', Rule::enum(InterventionOrigin::class)],
            'overdue' => ['nullable', 'boolean'],
            'search' => ['nullable', 'string', 'max:80'],
            'search_in' => ['nullable', Rule::in(['all', 'subject', 'property', 'supplier'])],
            'tab' => ['nullable', Rule::enum(InterventionTab::class)],
            'property_id' => ['nullable', 'uuid'],
            'lease_id' => ['nullable', 'uuid'],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000', 'prohibits:cursor'],
            'sort' => ['nullable', 'prohibits:cursor', Rule::in(['priority', 'due', 'recent'])],
            'due_from' => ['nullable', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'due_to' => ['nullable', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-02', ...($this->filled('due_from') ? ['after:due_from'] : [])],
        ];
    }

    public function filters(): InterventionFilters
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new InterventionFilters(
            isset($v['status']) ? (string) $v['status'] : null,
            isset($v['priority']) ? (string) $v['priority'] : null,
            isset($v['unit_id']) ? (string) $v['unit_id'] : null,
            isset($v['supplier_party_id']) ? (string) $v['supplier_party_id'] : null,
            isset($v['origin']) ? (string) $v['origin'] : null,
            $this->boolean('overdue'),
            isset($v['search']) ? trim((string) $v['search']) : null,
            isset($v['due_from']) ? (string) $v['due_from'] : null,
            isset($v['due_to']) ? (string) $v['due_to'] : null,
            isset($v['cursor']) ? (string) $v['cursor'] : null,
            $this->perPage(),
            isset($v['tab']) ? InterventionTab::from((string) $v['tab']) : null,
            isset($v['search_in']) ? (string) $v['search_in'] : null,
            isset($v['property_id']) ? (string) $v['property_id'] : null,
            isset($v['lease_id']) ? (string) $v['lease_id'] : null,
            isset($v['page']) || isset($v['sort']) ? $this->integer('page', 1) : null,
            isset($v['sort']) ? (string) $v['sort'] : 'priority',
        );
    }
}
