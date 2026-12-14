<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\MandantRowData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property MandantRowData $resource
 */
final class MandantRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;

        return [
            'mandant' => AgencyShape::mandant($ligne->party),
            'state' => $ligne->state,
            'mandate' => [
                'id' => $ligne->mainMandate->id,
                'reference' => $ligne->mainMandate->reference,
                'end_date' => $ligne->endDate,
            ],
            'running_mandate_count' => $ligne->runningCount,
            'unit_count' => count($ligne->units),
            'monthly_rent' => Amount::of($ligne->monthlyRent),
            'payable' => $ligne->payable === null ? null : Amount::of($ligne->payable),
            'debt' => $ligne->debt === null ? null : Amount::of($ligne->debt),
            'iban_last4' => $ligne->ibanLast4,
        ];
    }
}
