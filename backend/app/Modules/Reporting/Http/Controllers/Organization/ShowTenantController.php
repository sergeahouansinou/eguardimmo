<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Http\Resources\TenantRowResource;
use App\Modules\Reporting\Queries\Tenancy\TenantDetail;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowTenantController
{
    public function __invoke(Request $request, string $party, TenantDetail $fiche): JsonResponse
    {
        $detail = $fiche->of($party, CarbonImmutable::today());
        $principal = $detail->row->lease;

        return response()->json(['data' => [
            ...(new TenantRowResource($detail->row))->toArray($request),
            'address' => $detail->row->party->address,
            'portal_active' => $detail->portalActive,
            'iban_last4' => $detail->ibanLast4,
            'punctuality' => ['on_time' => $detail->paidOnTime, 'total' => $detail->fallenDue, 'percent' => $detail->fallenDue === 0 ? null : intdiv($detail->paidOnTime * 100, $detail->fallenDue)],
            'installments' => $principal === null || $detail->installments === null ? null : [
                'total' => $detail->installments['total'],
                'paid' => $detail->installments['paid'],
                'unpaid' => $principal->debt === null ? 0 : $principal->debt->installments,
                'settled_on' => (object) $detail->installments['settled_on'],
            ],
            'leases' => array_map(fn (LeaseCardData $bail): array => [
                ...TenancyShape::lease($bail),
                'unit' => TenancyShape::unit($bail),
                'rent' => TenancyShape::rent($bail->rent),
                'guarantors' => TenancyShape::parties($bail->guarantors),
            ], $detail->leases),
            'counts' => $detail->counts,
        ]]);
    }
}
