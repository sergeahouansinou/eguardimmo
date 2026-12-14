<?php

declare(strict_types=1);

namespace App\Modules\Charges\Http\Requests;

use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class StatementOverviewRequest extends FormRequest
{
    use ReadsListWindow;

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
            ...$this->windowRules(['unit', 'tenant', 'balance', 'provisions', 'actual']),
            'year' => ['nullable', 'integer', 'between:2000,2100'],
            'tab' => ['nullable', Rule::in(['all', 'draft', 'sent', 'settled'])],
            'in' => ['nullable', Rule::in(['all', 'tenant', 'unit', 'property'])],
            'property' => ['nullable', 'uuid'],
            'mandant' => ['nullable', 'uuid'],
        ];
    }
}
