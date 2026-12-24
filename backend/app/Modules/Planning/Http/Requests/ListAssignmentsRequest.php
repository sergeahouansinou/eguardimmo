<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class ListAssignmentsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * Période semi-ouverte [from, to).
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            'from' => ['required', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'to' => ['required', 'date_format:Y-m-d', 'after:from', 'before:2100-01-02'],
            'collaborator' => ['nullable', 'string', 'regex:/^(me|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i'],
            'service' => ['nullable', 'uuid'],
        ];
    }

    public function from(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->validated('from'), 'UTC');
    }

    public function to(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->validated('to'), 'UTC');
    }

    public function collaborator(string $userId): ?string
    {
        $valeur = $this->filled('collaborator') ? (string) $this->validated('collaborator') : null;

        return $valeur === 'me' ? $userId : $valeur;
    }

    public function serviceId(): ?string
    {
        return $this->filled('service') ? (string) $this->validated('service') : null;
    }
}
