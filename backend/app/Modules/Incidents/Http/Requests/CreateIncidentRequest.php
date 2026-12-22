<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Requests;

use App\Modules\Incidents\Data\NewIncidentData;
use App\Modules\Incidents\Enums\IncidentCondition;
use App\Modules\Incidents\Enums\IncidentPriority;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class CreateIncidentRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Ni `status`, ni `reported_by_user_id`, ni `reported_on`, ni `lease_id` : ils ne se lisent jamais du client.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'unit_id' => ['required', 'uuid'],
            'zone' => ['required', 'string', 'min:1', 'max:80'],
            'element' => ['required', 'string', 'min:1', 'max:120'],
            'condition' => ['nullable', Rule::enum(IncidentCondition::class)],
            'condition_note' => ['nullable', 'string', 'max:500'],
            'inspection_id' => ['nullable', 'uuid'],
            'inspection_element_id' => ['nullable', 'uuid'],
            'priority' => ['required', Rule::enum(IncidentPriority::class)],
            'description' => ['required', 'string', 'min:3', 'max:1000'],
            'client_id' => ['nullable', 'uuid'],
        ];
    }

    public function toData(): NewIncidentData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new NewIncidentData(
            unitId: (string) $v['unit_id'],
            zone: trim((string) $v['zone']),
            element: trim((string) $v['element']),
            condition: isset($v['condition']) ? IncidentCondition::from((string) $v['condition']) : null,
            conditionNote: isset($v['condition_note']) ? trim((string) $v['condition_note']) : null,
            inspectionId: isset($v['inspection_id']) ? (string) $v['inspection_id'] : null,
            inspectionElementId: isset($v['inspection_element_id']) ? (string) $v['inspection_element_id'] : null,
            priority: IncidentPriority::from((string) $v['priority']),
            description: trim((string) $v['description']),
            clientId: isset($v['client_id']) ? (string) $v['client_id'] : null,
        );
    }
}
