<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Enums\BalanceSide;
use App\Modules\Accounting\Support\ReadsLedgerCurrency;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListSubAccountsRequest extends FormRequest
{
    use ReadsLedgerCurrency;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        return [
            'currency' => $this->currencyRules(),
            'as_of' => ['nullable', 'date_format:Y-m-d'],
            'q' => ['nullable', 'string', 'max:100'],
            'balance' => ['nullable', Rule::enum(BalanceSide::class)],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function asOf(): CarbonImmutable
    {
        return $this->day('as_of') ?? CarbonImmutable::today();
    }

    public function search(): ?string
    {
        return $this->texte('q');
    }

    public function side(): BalanceSide
    {
        return BalanceSide::from($this->texte('balance') ?? BalanceSide::All->value);
    }
}
