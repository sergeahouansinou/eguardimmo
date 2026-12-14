<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\MandateRowData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property MandateRowData $resource
 */
final class MandateRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;
        $mandat = $ligne->mandate;

        return [
            'id' => $mandat->id,
            'reference' => $mandat->reference,
            'status' => $mandat->status->value,
            'state' => $ligne->state,
            'mandant' => AgencyShape::mandant($ligne->mandant),
            'unit_count' => count($ligne->units),
            'monthly_rent' => Amount::of($ligne->monthlyRent),
            'fee' => $ligne->fee,
            'payout_day' => $ligne->payoutDay,
            'start_date' => $mandat->startsOn,
            'end_date' => $ligne->endDate,
            'tacit_renewal' => $mandat->tacitRenewal,
            'is_archived' => $mandat->isArchived,
        ];
    }
}
