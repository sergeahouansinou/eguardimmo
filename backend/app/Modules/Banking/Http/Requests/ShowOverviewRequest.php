<?php

declare(strict_types=1);

namespace App\Modules\Banking\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class ShowOverviewRequest extends FormRequest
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
        return ['account_id' => ['nullable', 'uuid']];
    }

    public function account(): ?string
    {
        return $this->filled('account_id') ? (string) $this->string('account_id') : null;
    }
}
