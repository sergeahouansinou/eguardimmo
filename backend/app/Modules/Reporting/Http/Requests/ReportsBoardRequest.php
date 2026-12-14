<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Queries\DueReports;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Foundation\Http\FormRequest;

final class ReportsBoardRequest extends FormRequest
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
            'from' => ['nullable', 'required_with:to', 'date_format:Y-m-d'],
            'to' => ['bail', 'nullable', 'required_with:from', 'date_format:Y-m-d', 'after_or_equal:from', $this->unAnAuPlus()],
        ];
    }

    /**
     * @return array{from: CarbonImmutable, to: CarbonImmutable}
     */
    public function period(CarbonImmutable $today): array
    {
        return $this->filled('from')
            ? ['from' => CarbonImmutable::parse($this->string('from')->value()), 'to' => CarbonImmutable::parse($this->string('to')->value())]
            : DueReports::lastPeriod($today);
    }

    private function unAnAuPlus(): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec): void {
            $debut = $this->input('from');

            if (is_string($debut) && is_string($valeur) && strtotime($debut) !== false && CarbonImmutable::parse($valeur)->greaterThanOrEqualTo(CarbonImmutable::parse($debut)->addYear())) {
                $echec('La période ne peut pas dépasser un an.');
            }
        };
    }
}
