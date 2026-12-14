<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

/**
 * @phpstan-require-extends FormRequest
 */
trait ReadsFinancePeriod
{
    public function from(): CarbonImmutable
    {
        return CarbonImmutable::createFromFormat('!Y-m-d', (string) $this->validated('from')) ?? CarbonImmutable::today();
    }

    public function to(): CarbonImmutable
    {
        return CarbonImmutable::createFromFormat('!Y-m-d', (string) $this->validated('to')) ?? CarbonImmutable::today();
    }

    /**
     * @return array<string, list<mixed>>
     */
    private function periodRules(int $moisMax): array
    {
        return [
            'from' => ['required', 'date_format:Y-m-d'],
            'to' => ['required', 'date_format:Y-m-d', 'after_or_equal:from', $this->withinLimit($moisMax)],
        ];
    }

    private function withinLimit(int $moisMax): Closure
    {
        return function (string $attribute, mixed $valeur, Closure $fail) use ($moisMax): void {
            $debut = CarbonImmutable::createFromFormat('!Y-m-d', (string) $this->input('from'));
            $fin = CarbonImmutable::createFromFormat('!Y-m-d', (string) $valeur);

            if ($debut !== null && $fin !== null && $fin->greaterThanOrEqualTo($debut->addMonthsNoOverflow($moisMax))) {
                $fail("La période ne peut pas dépasser {$moisMax} mois.");
            }
        };
    }
}
