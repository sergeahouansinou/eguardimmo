<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Resources;

use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\TenancyShape;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property LeaseCardData $resource
 */
final class LeaseCardResource extends JsonResource
{
    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $bail = $this->resource;

        return [
            ...TenancyShape::lease($bail),
            'unit' => TenancyShape::unit($bail),
            'tenants' => TenancyShape::parties($bail->tenants),
            'mandant' => TenancyShape::party($bail->mandant),
            'rent' => TenancyShape::rent($bail->rent),
            'debt' => AgencyShape::debt($bail->debt),
            'next_revision_on' => $bail->nextRevisionOn,
            'insurance' => TenancyShape::insurance($bail),
        ];
    }
}
