<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Requests;

use App\Modules\Incidents\Data\NewCorrectiveTaskData;
use Illuminate\Foundation\Http\FormRequest;

final class CreateCorrectiveTaskRequest extends FormRequest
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
        return [
            'title' => ['required', 'string', 'min:1', 'max:120', 'not_regex:/[<>]/'],
            'due_on' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'assignee_user_id' => ['nullable', 'uuid'],
            'remind_days_before' => ['nullable', 'integer', 'min:0', 'max:90'],
            'client_id' => ['nullable', 'uuid'],
        ];
    }

    public function toData(): NewCorrectiveTaskData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new NewCorrectiveTaskData(
            title: trim((string) $v['title']),
            dueOn: (string) $v['due_on'],
            assigneeUserId: isset($v['assignee_user_id']) ? (string) $v['assignee_user_id'] : null,
            remindDaysBefore: isset($v['remind_days_before']) ? (int) $v['remind_days_before'] : null,
            clientId: isset($v['client_id']) ? (string) $v['client_id'] : null,
        );
    }
}
