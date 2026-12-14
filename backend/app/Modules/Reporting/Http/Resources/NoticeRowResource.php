<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\NoticeRowData;
use App\Modules\Reporting\Support\TenancyShape;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property NoticeRowData $resource
 */
final class NoticeRowResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $ligne = $this->resource;
        $sortie = $ligne->exitInspection;

        return [
            'id' => $ligne->id,
            'notice_request_id' => $ligne->requestId,
            'state' => $ligne->state,
            'lease' => ['id' => $ligne->lease->lease->id, 'reference' => $ligne->lease->lease->reference],
            'tenants' => TenancyShape::parties($ligne->lease->tenants),
            'unit' => TenancyShape::unit($ligne->lease),
            'mandant' => TenancyShape::party($ligne->lease->mandant),
            'received_on' => $ligne->receivedOn,
            'departure_on' => $ligne->departureOn,
            'given_by' => $ligne->givenBy,
            'reason_key' => $ligne->reasonKey,
            'notice_months' => $ligne->noticeMonths,
            'submitted_by' => $ligne->submittedBy,
            'exit_inspection' => $sortie === null ? null : [
                'id' => $sortie->id,
                'performed_on' => $sortie->performedOn,
                'published_on' => $sortie->publishedOn,
            ],
        ];
    }
}
