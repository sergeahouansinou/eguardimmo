<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class AssignTaskRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return ['assignee_user_id' => ['present', 'nullable', 'uuid']];
    }

    public function assigneeUserId(): ?string
    {
        return $this->filled('assignee_user_id') ? (string) $this->validated('assignee_user_id') : null;
    }
}
