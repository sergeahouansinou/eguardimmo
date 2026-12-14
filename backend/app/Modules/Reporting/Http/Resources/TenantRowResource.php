<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\TenantRowData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\TenancyShape;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property TenantRowData $resource
 */
final class TenantRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;
        $bail = $ligne->lease;
        $position = $bail?->standing;

        return [
            'id' => $ligne->party->id,
            'display_name' => $ligne->party->displayName,
            'kind' => $ligne->party->kind->value,
            'email' => $ligne->party->email,
            'phone' => $ligne->party->phone,
            'is_archived' => $ligne->party->isArchived,
            'since' => $ligne->since,
            'state' => $ligne->state,
            'lease' => $bail === null ? null : TenancyShape::lease($bail),
            'leases_count' => count($ligne->leaseIds),
            'unit' => $bail === null ? null : TenancyShape::unit($bail),
            'mandant' => TenancyShape::party($bail?->mandant),
            'rent' => TenancyShape::rent($bail?->rent),
            'debt' => AgencyShape::debt($ligne->debt),
            'follow_ups' => $ligne->followUps,
            'last_payment' => $position?->lastPaidOn === null ? null : ['received_on' => $position->lastPaidOn, 'amount' => $position->lastAmount === null ? null : Amount::of($position->lastAmount)],
            'insurance' => $bail === null ? null : TenancyShape::insurance($bail),
        ];
    }
}
