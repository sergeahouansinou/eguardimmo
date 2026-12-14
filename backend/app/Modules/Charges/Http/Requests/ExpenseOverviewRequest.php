<?php

declare(strict_types=1);

namespace App\Modules\Charges\Http\Requests;

use App\Modules\Charges\Enums\ExpenseSettlement;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ExpenseOverviewRequest extends FormRequest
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
            ...$this->windowRules(['date', 'amount', 'supplier']),
            'tab' => ['nullable', Rule::in(['all', 'to_approve', 'to_pay', 'paid'])],
            'in' => ['nullable', Rule::in(['all', 'supplier', 'property', 'category'])],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'category' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'mandant' => ['nullable', 'uuid'],
            'supplier' => ['nullable', 'uuid'],
            'settlement' => ['nullable', Rule::enum(ExpenseSettlement::class)],
        ];
    }
}
