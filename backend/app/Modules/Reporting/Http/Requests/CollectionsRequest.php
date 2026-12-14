<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Shared\Http\ReadsListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use Illuminate\Validation\Validator;

final class CollectionsRequest extends FormRequest
{
    use ReadsListWindow;

    public const array METHODS = ['transfer', 'cheque', 'cash', 'direct_debit', 'card'];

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
            ...$this->windowRules(['date', 'amount', 'tenant', 'mandant']),
            'tab' => ['nullable', Rule::in(['received', 'to_reconcile', 'rejected'])],
            'in' => ['nullable', Rule::in(['all', 'tenant', 'property', 'reference'])],
            'from' => ['nullable', 'date_format:Y-m-d', 'required_with:to'],
            'to' => ['nullable', 'date_format:Y-m-d', 'required_with:from', 'after_or_equal:from'],
            'compare_from' => ['nullable', 'date_format:Y-m-d', 'required_with:compare_to'],
            'compare_to' => ['nullable', 'date_format:Y-m-d', 'required_with:compare_from', 'after_or_equal:compare_from'],
            'method' => ['nullable', 'array', 'max:5'],
            'method.*' => [Rule::in(self::METHODS)],
            'mandant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
            'amount_min' => ['nullable', 'integer', 'min:0'],
            'amount_max' => ['nullable', 'integer', 'min:0'],
        ];
    }

    /**
     * @return list<callable(Validator): void>
     */
    public function after(): array
    {
        return [function (Validator $validation): void {
            foreach ([['from', 'to'], ['compare_from', 'compare_to']] as [$debut, $fin]) {
                if ($validation->errors()->hasAny([$debut, $fin]) || ! $this->filled([$debut, $fin])) {
                    continue;
                }

                if (CarbonImmutable::parse($this->string($debut)->value())->addYear()->lessThan(CarbonImmutable::parse($this->string($fin)->value()))) {
                    $validation->errors()->add($fin, 'La période ne peut pas dépasser un an.');
                }
            }
        }];
    }
}
