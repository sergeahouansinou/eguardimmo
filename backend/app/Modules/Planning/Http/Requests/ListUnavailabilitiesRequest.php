<?php

declare(strict_types=1);

namespace App\Modules\Planning\Http\Requests;

use App\Shared\Http\PaginatesWithCursor;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListUnavailabilitiesRequest extends FormRequest
{
    use PaginatesWithCursor;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * Période semi-ouverte [from, to) : les indisponibilités qui la touchent.
     *
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return [
            ...$this->paginationRules(['start_on' => 'date', 'id' => 'uuid']),
            'from' => ['nullable', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after:from', 'before:2100-01-02'],
            'approval' => ['nullable', Rule::in(['approved', 'pending'])],
            'collaborator' => ['nullable', 'string', 'regex:/^(me|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i'],
        ];
    }

    public function from(): ?string
    {
        return $this->filled('from') ? (string) $this->validated('from') : null;
    }

    public function to(): ?string
    {
        return $this->filled('to') ? (string) $this->validated('to') : null;
    }

    public function approval(): ?string
    {
        return $this->filled('approval') ? (string) $this->validated('approval') : null;
    }

    public function collaborator(string $userId): ?string
    {
        $valeur = $this->filled('collaborator') ? (string) $this->validated('collaborator') : null;

        return $valeur === 'me' ? $userId : $valeur;
    }
}
