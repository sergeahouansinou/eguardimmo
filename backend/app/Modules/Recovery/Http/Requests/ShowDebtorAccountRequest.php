<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ShowDebtorAccountRequest extends FormRequest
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
        return ['lease' => ['nullable', 'uuid']];
    }

    public function leaseId(): ?string
    {
        return $this->filled('lease') ? (string) $this->validated('lease') : null;
    }
}
