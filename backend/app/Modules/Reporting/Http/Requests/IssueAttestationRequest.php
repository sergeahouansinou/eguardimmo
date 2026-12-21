<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Requests;

use App\Modules\Reporting\Data\NewAttestationData;
use App\Modules\Reporting\Enums\AttestationType;
use Carbon\CarbonImmutable;
use Closure;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

final class IssueAttestationRequest extends FormRequest
{
    private const int MOIS_MAX = 24;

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
            'type' => ['required', Rule::enum(AttestationType::class)],
            'period_start' => ['required_if:type,rent', 'prohibited_if:type,residence', 'date_format:Y-m-d', 'before_or_equal:period_end'],
            'period_end' => ['required_if:type,rent', 'prohibited_if:type,residence', 'date_format:Y-m-d', 'before_or_equal:today', $this->vingtQuatreMois()],
            'as_of' => ['prohibited_if:type,rent', 'nullable', 'date_format:Y-m-d', 'before_or_equal:today'],
        ];
    }

    public function toData(string $leaseId, CarbonImmutable $aujourdhui): NewAttestationData
    {
        $type = AttestationType::from($this->string('type')->toString());
        $loyer = $type === AttestationType::Rent;

        return new NewAttestationData(
            $leaseId,
            $type,
            $loyer ? $this->string('period_start')->toString() : null,
            $loyer ? $this->string('period_end')->toString() : null,
            $loyer ? null : ($this->filled('as_of') ? $this->string('as_of')->toString() : $aujourdhui->toDateString()),
        );
    }

    private function vingtQuatreMois(): Closure
    {
        return function (string $attribut, mixed $valeur, Closure $echec): void {
            $debut = $this->input('period_start');

            if (is_string($debut) && is_string($valeur) && strtotime($debut) !== false && strtotime($valeur) !== false
                && CarbonImmutable::parse($valeur)->greaterThanOrEqualTo(CarbonImmutable::parse($debut)->addMonths(self::MOIS_MAX))) {
                $echec('La période ne peut pas dépasser 24 mois.');
            }
        };
    }
}
