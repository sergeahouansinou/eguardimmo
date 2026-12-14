<?php

declare(strict_types=1);

namespace App\Modules\Invoicing\Http\Requests;

use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class InvoiceOverviewRequest extends FormRequest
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
            ...$this->windowRules(['issued_on', 'due_on', 'total', 'party', 'number']),
            'tab' => ['nullable', Rule::in(['all', 'draft', 'sent', 'overdue', 'paid'])],
            'in' => ['nullable', Rule::in(['all', 'number', 'party', 'subject'])],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'party' => ['nullable', 'uuid'],
            'state' => ['nullable', Rule::in(['draft', 'sent', 'overdue', 'paid', 'cancelled', 'credit_note'])],
            'amount_min' => ['nullable', 'integer', 'min:0'],
            'amount_max' => ['nullable', 'integer', 'min:0'],
        ];
    }
}
