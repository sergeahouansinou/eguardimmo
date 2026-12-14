<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Support\ReadsFinancePeriod;
use Illuminate\Foundation\Http\FormRequest;

final class FinancePeriodRequest extends FormRequest
{
    use ReadsFinancePeriod;

    public const int MONTHS_MAX = 36;

    public function authorize(): bool
    {
        return true;
    }

    /**
     * @return array<string, list<mixed>>
     */
    public function rules(): array
    {
        return $this->periodRules(self::MONTHS_MAX);
    }
}
