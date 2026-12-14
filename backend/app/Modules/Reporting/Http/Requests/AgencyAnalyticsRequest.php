<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Support\ReadsFinancePeriod;
use Illuminate\Foundation\Http\FormRequest;

final class AgencyAnalyticsRequest extends FormRequest
{
    use ReadsFinancePeriod;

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
            ...$this->periodRules(FinancePeriodRequest::MONTHS_MAX),
            'mandant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
        ];
    }

    public function mandant(): ?string
    {
        return $this->filled('mandant') ? (string) $this->string('mandant') : null;
    }

    public function property(): ?string
    {
        return $this->filled('property') ? (string) $this->string('property') : null;
    }
}
