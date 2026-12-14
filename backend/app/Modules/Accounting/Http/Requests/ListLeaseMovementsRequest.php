<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Http\Requests;

use App\Modules\Accounting\Data\LineFilters;
use App\Modules\Accounting\Enums\Lettering;
use App\Modules\Accounting\Enums\LineOrder;
use App\Modules\Accounting\Enums\Side;
use App\Modules\Accounting\Support\ReadsLedgerCurrency;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class ListLeaseMovementsRequest extends FormRequest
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
            'from' => ['required', 'date_format:Y-m-d'],
            'to' => ['required', 'date_format:Y-m-d', 'after_or_equal:from'],
            'movement' => ['nullable', Rule::enum(Side::class)],
            'lettering' => ['nullable', Rule::enum(Lettering::class)],
            'q' => ['nullable', 'string', 'max:100'],
            'page' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function toData(string $leaseId): LineFilters
    {
        return new LineFilters(
            currency: $this->currencyCode(),
            order: LineOrder::Statement,
            leaseId: strtolower($leaseId),
            from: $this->day('from'),
            to: $this->day('to'),
            lettering: Lettering::from($this->texte('lettering') ?? Lettering::All->value),
            side: $this->filled('movement') ? Side::from((string) $this->string('movement')) : null,
            search: $this->texte('q'),
            page: $this->integer('page', 1),
            perPage: $this->integer('per_page', 25),
        );
    }
}
