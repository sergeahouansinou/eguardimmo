<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Support\ReadsLedgerCurrency;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class ShowLedgerSummaryRequest extends FormRequest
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
        ];
    }

    public function asOf(): CarbonImmutable
    {
        return $this->day('as_of') ?? CarbonImmutable::today();
    }
}
