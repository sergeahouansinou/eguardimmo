<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class ShowAgedBalanceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return ['as_of' => ['nullable', 'date_format:Y-m-d', 'after_or_equal:2000-01-01', 'before_or_equal:today']];
    }

    public function asOf(CarbonImmutable $today): CarbonImmutable
    {
        return $this->filled('as_of') ? CarbonImmutable::parse((string) $this->validated('as_of')) : $today;
    }
}
