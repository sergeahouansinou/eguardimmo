<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ShowStatsRequest extends FormRequest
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
        return ['date' => ['nullable', 'date_format:Y-m-d', 'after:2000-01-01', 'before:2100-01-01']];
    }

    public function day(): ?string
    {
        return $this->filled('date') ? (string) $this->validated('date') : null;
    }
}
