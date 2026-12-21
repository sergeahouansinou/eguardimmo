<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Models\LeaseAttestation;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LeaseAttestation $resource
 */
final class LeaseAttestationResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $a = $this->resource;
        $devise = $a->currency;
        $montant = fn (?int $valeur): array => ['amount' => (int) $valeur, 'currency' => $devise];
        $instantane = $a->snapshot;

        return [
            'id' => $a->id,
            'number' => $a->number,
            'type' => $a->type->value,
            'lease_id' => $a->lease_id,
            'lease_reference' => $instantane['lease']['reference'] ?? null,
            'period' => $a->period_start === null ? null : ['start' => $a->period_start->toDateString(), 'end' => $a->period_end?->toDateString()],
            'as_of' => $a->as_of?->toDateString(),
            'currency' => $devise,
            'totals' => $a->total_amount === null ? null : ['rent' => $montant($a->rent_amount), 'charges' => $montant($a->charges_amount), 'total' => $montant($a->total_amount)],
            'tenants' => $instantane['tenants'] ?? [],
            'unit' => $instantane['unit'] ?? null,
            'issued_at' => $a->issued_at->toIso8601String(),
        ];
    }
}
