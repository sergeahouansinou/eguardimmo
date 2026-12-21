<?php

declare(strict_types=1);

namespace App\Modules\Listings\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class AnswerLeadRequest extends FormRequest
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
        return ['event_id' => ['nullable', 'uuid']];
    }

    public function eventId(): ?string
    {
        return $this->filled('event_id') ? (string) $this->validated('event_id') : null;
    }
}
