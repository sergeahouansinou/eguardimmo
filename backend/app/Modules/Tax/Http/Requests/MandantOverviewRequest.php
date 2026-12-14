<?php

declare(strict_types=1);

namespace App\Modules\Tax\Http\Requests;

use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class MandantOverviewRequest extends FormRequest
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
            ...$this->windowRules(['mandant', 'gross', 'deductible', 'net']),
            'year' => ['nullable', 'integer', 'between:'.config('tax.income_year_min').','.config('tax.income_year_max')],
            'tab' => ['nullable', Rule::in(['all', 'to_check', 'sent'])],
            'state' => ['nullable', Rule::in(['to_generate', 'to_check', 'ready', 'sent', 'unsupported'])],
        ];
    }
}
