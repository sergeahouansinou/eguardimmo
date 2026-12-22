<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Http\Requests;

use App\Modules\Incidents\Enums\IncidentStatus;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ChangeIncidentStatusRequest extends FormRequest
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
            'status' => ['required', Rule::enum(IncidentStatus::class)],
            'lock_version' => ['required', 'integer', 'min:1'],
        ];
    }

    public function status(): IncidentStatus
    {
        return IncidentStatus::from((string) $this->validated('status'));
    }

    public function lockVersion(): int
    {
        return (int) $this->validated('lock_version');
    }
}
