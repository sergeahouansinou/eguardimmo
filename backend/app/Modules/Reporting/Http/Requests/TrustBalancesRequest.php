<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class TrustBalancesRequest extends FormRequest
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
        return [
            'as_of' => ['nullable', 'date_format:Y-m-d', 'before_or_equal:'.CarbonImmutable::today()->toDateString()],
            'group' => ['nullable', 'in:mandant,lease'],
        ];
    }

    public function asOf(CarbonImmutable $today): CarbonImmutable
    {
        return $this->filled('as_of') ? CarbonImmutable::parse($this->string('as_of')->value()) : $today;
    }

    /**
     * @return 'mandant'|'lease'
     */
    public function group(): string
    {
        return $this->input('group') === 'lease' ? 'lease' : 'mandant';
    }
}
