<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;
use LogicException;
use Money\Currencies\ISOCurrencies;
use Money\Currency;

final class AccountLedgerRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, mixed>
     */
    public function rules(): array
    {
        $devises = array_map(fn (Currency $devise): string => $devise->getCode(), iterator_to_array(new ISOCurrencies));

        return [
            'account' => ['required', 'uuid'],
            'currency' => ['required', 'string', Rule::in($devises)],
            'from' => ['required', 'date_format:Y-m-d'],
            'to' => ['required', 'date_format:Y-m-d', 'after_or_equal:from'],
            'party' => ['sometimes', 'uuid'],
        ];
    }

    public function account(): string
    {
        return (string) $this->string('account');
    }

    public function party(): ?string
    {
        return $this->filled('party') ? (string) $this->string('party') : null;
    }

    public function currency(): Currency
    {
        $code = (string) $this->string('currency');

        return array_find(iterator_to_array(new ISOCurrencies), fn (Currency $devise): bool => $devise->getCode() === $code)
            ?? throw new LogicException('Devise non validée.');
    }

    public function from(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->string('from'))->startOfDay();
    }

    public function to(): CarbonImmutable
    {
        return CarbonImmutable::parse((string) $this->string('to'))->startOfDay();
    }
}
