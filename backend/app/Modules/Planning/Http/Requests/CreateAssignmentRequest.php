<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Modules\Planning\Data\NewAssignmentData;
use Illuminate\Foundation\Http\FormRequest;

final class CreateAssignmentRequest extends FormRequest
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
            'service_id' => ['required', 'uuid'],
            'user_id' => ['required', 'uuid'],
            'on_date' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'notes' => ['nullable', 'string', 'max:500', 'not_regex:/[<>]/'],
        ];
    }

    public function toData(): NewAssignmentData
    {
        /** @var array<string, mixed> $v */
        $v = $this->validated();

        return new NewAssignmentData(
            serviceId: (string) $v['service_id'],
            userId: (string) $v['user_id'],
            onDate: (string) $v['on_date'],
            notes: isset($v['notes']) && trim((string) $v['notes']) !== '' ? trim((string) $v['notes']) : null,
        );
    }
}
