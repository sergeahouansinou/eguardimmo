<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class TerminationPreviewRequest extends FormRequest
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
            'notice_given_on' => ['nullable', 'date_format:Y-m-d', 'before_or_equal:today'],
            'effective_on' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:'.($this->filled('notice_given_on') ? 'notice_given_on' : 'today')],
        ];
    }

    public function noticeGivenOn(): ?string
    {
        return $this->filled('notice_given_on') ? (string) $this->validated('notice_given_on') : null;
    }

    public function effectiveOn(): ?string
    {
        return $this->filled('effective_on') ? (string) $this->validated('effective_on') : null;
    }
}
