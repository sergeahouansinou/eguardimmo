<?php

declare(strict_types=1);

namespace App\Modules\Payments\Http\Requests;

use App\Modules\Payments\Enums\OnlinePaymentMethod;
use App\Shared\Http\ReadsListWindow;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class OnlinePaymentOverviewRequest extends FormRequest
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
            ...$this->windowRules(['date', 'amount', 'tenant']),
            'tab' => ['nullable', Rule::in(['all', 'paid', 'processing', 'failed'])],
            'in' => ['nullable', Rule::in(['all', 'tenant', 'property', 'reference'])],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'to' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:from'],
            'method' => ['nullable', Rule::enum(OnlinePaymentMethod::class)],
            'state' => ['nullable', Rule::in(['paid', 'processing', 'failed', 'cancelled'])],
            'property' => ['nullable', 'uuid'],
        ];
    }
}
