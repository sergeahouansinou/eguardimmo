<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Modules\Planning\Data\NewServiceData;
use App\Modules\Planning\Enums\ServiceType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CreateServiceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni `status`, ni `number`, ni `created_by_user_id` : ils ne se lisent jamais du client.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'min:1', 'max:120', 'not_regex:/[<>]/'],
            'type' => ['required', Rule::enum(ServiceType::class)],
            'start_time' => ['required', 'date_format:H:i'],
            'end_time' => ['required', 'date_format:H:i', 'different:start_time'],
            'color' => ['nullable', 'regex:/^#[0-9A-Fa-f]{6}$/'],
            'recurrence_days' => ['nullable', 'array', 'max:7'],
            'recurrence_days.*' => ['integer', 'between:1,7', 'distinct'],
            'description' => ['nullable', 'string', 'max:1000', 'not_regex:/[<>]/'],
        ];
    }

    public function toData(): NewServiceData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();
        $jours = array_map(intval(...), (array) ($v['recurrence_days'] ?? []));
        sort($jours);

        return new NewServiceData(
            name: trim((string) $v['name']),
            type: ServiceType::from((string) $v['type']),
            startTime: (string) $v['start_time'],
            endTime: (string) $v['end_time'],
            color: isset($v['color']) ? strtoupper((string) $v['color']) : null,
            recurrenceDays: $jours,
            description: isset($v['description']) && trim((string) $v['description']) !== '' ? trim((string) $v['description']) : null,
        );
    }
}
