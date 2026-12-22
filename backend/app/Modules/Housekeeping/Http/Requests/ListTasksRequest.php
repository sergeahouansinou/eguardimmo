<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use App\Modules\Housekeeping\Data\TaskFilters;
use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;
use App\Modules\Housekeeping\Enums\TaskStatus;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListTasksRequest extends FormRequest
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
            ...$this->paginationRules(['scheduled_on' => 'date', 'id' => 'uuid']),
            'status' => ['nullable', Rule::enum(TaskStatus::class)],
            'assignee' => ['nullable', 'string', 'regex:/^(me|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i'],
            'property' => ['nullable', 'uuid'],
            'unit' => ['nullable', 'uuid'],
            'priority' => ['nullable', Rule::enum(Priority::class)],
            'cleaning_type' => ['nullable', Rule::enum(CleaningType::class)],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', ...($this->filled('from') ? ['after_or_equal:from'] : [])],
            'q' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function filters(string $userId): TaskFilters
    {
        $responsable = $this->filled('assignee') ? (string) $this->validated('assignee') : null;

        return new TaskFilters(
            status: $this->filled('status') ? TaskStatus::from((string) $this->validated('status')) : null,
            assigneeUserId: $responsable === 'me' ? $userId : $responsable,
            propertyId: $this->filled('property') ? (string) $this->validated('property') : null,
            unitId: $this->filled('unit') ? (string) $this->validated('unit') : null,
            priority: $this->filled('priority') ? Priority::from((string) $this->validated('priority')) : null,
            cleaningType: $this->filled('cleaning_type') ? CleaningType::from((string) $this->validated('cleaning_type')) : null,
            scheduledFrom: $this->filled('from') ? (string) $this->validated('from') : null,
            scheduledTo: $this->filled('to') ? (string) $this->validated('to') : null,
            search: $this->filled('q') ? trim((string) $this->validated('q')) : null,
            perPage: $this->perPage(),
        );
    }
}
