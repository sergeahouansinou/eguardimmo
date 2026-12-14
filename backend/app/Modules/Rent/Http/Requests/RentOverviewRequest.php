<?php

declare(strict_types=1);

namespace App\Modules\Rent\Http\Requests;

use App\Modules\Leases\Enums\LettingKind;
use App\Shared\Http\ReadsListWindow;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class RentOverviewRequest extends FormRequest
{
    use ReadsListWindow;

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
            ...$this->windowRules(['due_date', 'tenant', 'total', 'outstanding']),
            'month' => ['nullable', 'date_format:Y-m'],
            'tab' => ['nullable', Rule::in(['all', 'unpaid', 'receipts_pending'])],
            'in' => ['nullable', Rule::in(['all', 'tenant', 'property', 'lease'])],
            'status' => ['nullable', Rule::in(['upcoming', 'issued', 'partially_paid', 'paid', 'overdue'])],
            'letting_kind' => ['nullable', Rule::enum(LettingKind::class)],
            'mandant' => ['nullable', 'uuid'],
            'property' => ['nullable', 'uuid'],
        ];
    }

    public function month(CarbonImmutable $today): CarbonImmutable
    {
        $mois = $this->text('month');

        return CarbonImmutable::parse(($mois ?? $today->format('Y-m')).'-01')->startOfDay();
    }
}
