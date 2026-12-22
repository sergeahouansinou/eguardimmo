<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Modules\Planning\Data\TaskFilters;
use App\Modules\Planning\Enums\TaskPriority;
use App\Modules\Planning\Enums\TaskStatus;
use App\Modules\Planning\Enums\TaskTab;
use App\Modules\Planning\Support\TaskRules;
use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListTasksRequest extends FormRequest
{
    use PaginatesWithCursor;

    public const array RECHERCHES = ['all', 'title', 'property', 'tenant', 'assignee'];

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
            ...$this->paginationRules(['due_on' => 'date', 'id' => 'uuid']),
            ...TaskRules::filters($this->filled('due_from')),
            'tab' => ['nullable', Rule::enum(TaskTab::class)],
            'priority' => ['nullable', Rule::enum(TaskPriority::class)],
            'with_cancelled' => ['nullable', 'boolean'],
            'q' => ['nullable', 'string', 'max:100'],
            'search_in' => ['nullable', Rule::in(self::RECHERCHES)],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000', 'prohibits:cursor'],
        ];
    }

    public function filters(string $userId): TaskFilters
    {
        $responsable = $this->filled('assignee') ? (string) $this->validated('assignee') : null;

        return new TaskFilters(
            viewerUserId: $userId,
            status: $this->filled('status') ? TaskStatus::from((string) $this->validated('status')) : null,
            assigneeUserId: $responsable === 'me' ? $userId : $responsable,
            propertyId: $this->filled('property') ? (string) $this->validated('property') : null,
            unitId: $this->filled('unit') ? (string) $this->validated('unit') : null,
            dueFrom: $this->filled('due_from') ? (string) $this->validated('due_from') : null,
            dueTo: $this->filled('due_to') ? (string) $this->validated('due_to') : null,
            overdue: $this->boolean('overdue'),
            priority: $this->filled('priority') ? TaskPriority::from((string) $this->validated('priority')) : null,
            tab: $this->filled('tab') ? TaskTab::from((string) $this->validated('tab')) : null,
            search: $this->filled('q') ? trim((string) $this->validated('q')) : null,
            searchIn: $this->filled('search_in') ? (string) $this->validated('search_in') : 'all',
            page: $this->filled('page') ? $this->integer('page') : null,
            perPage: $this->perPage(),
            withCancelled: $this->boolean('with_cancelled'),
        );
    }
}
