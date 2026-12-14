<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class ListAccountsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<string>>
     */
    public function rules(): array
    {
        return [
            'as_of' => ['nullable', 'date_format:Y-m-d'],
            'from' => ['nullable', 'date_format:Y-m-d', ...($this->filled('as_of') ? ['before_or_equal:as_of'] : [])],
        ];
    }

    public function asOf(): ?CarbonImmutable
    {
        return $this->filled('as_of') ? CarbonImmutable::parse((string) $this->string('as_of')) : null;
    }

    public function from(): ?CarbonImmutable
    {
        return $this->filled('from') ? CarbonImmutable::parse((string) $this->string('from')) : null;
    }
}
