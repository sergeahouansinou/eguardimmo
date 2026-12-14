<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;

final class FundsFeesRequest extends FormRequest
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
            'month' => ['nullable', 'date_format:Y-m', 'prohibits:year'],
            'year' => ['nullable', 'integer', 'between:2000,2100'],
        ];
    }

    /**
     * @return array{from: CarbonImmutable, to: CarbonImmutable}
     */
    public function period(CarbonImmutable $today): array
    {
        if ($this->filled('year')) {
            $debut = CarbonImmutable::create($this->integer('year'), 1, 1) ?? $today->startOfYear();

            return ['from' => $debut, 'to' => $debut->endOfYear()->startOfDay()];
        }

        $debut = $this->filled('month') ? CarbonImmutable::parse($this->string('month')->value().'-01') : $today->startOfMonth();

        return ['from' => $debut, 'to' => $debut->endOfMonth()->startOfDay()];
    }
}
