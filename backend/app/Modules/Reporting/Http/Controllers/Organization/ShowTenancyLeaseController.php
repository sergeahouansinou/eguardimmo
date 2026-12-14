<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Http\Controllers\Organization;

use App\Modules\Reporting\Http\Resources\LeaseCardResource;
use App\Modules\Reporting\Queries\Tenancy\LeaseDetail;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\TenancyShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class ShowTenancyLeaseController
{
    public function __invoke(Request $request, string $lease, LeaseDetail $fiche): JsonResponse
    {
        $detail = $fiche->of($lease, CarbonImmutable::today());
        $bail = $detail->lease;
        $position = $bail->standing;

        return response()->json(['data' => [
            ...(new LeaseCardResource($bail))->toArray($request),
            'tenants' => array_map(fn (array $t): array => [...$t, 'portal_active' => in_array($t['id'], $detail->linkedPartyIds, true)], TenancyShape::parties($bail->tenants)),
            'guarantors' => TenancyShape::parties($bail->guarantors),
            'mandate' => TenancyShape::mandate($bail),
            'duration_months' => $bail->durationMonths,
            'tacit_renewal' => $bail->tacitRenewal,
            'due_day' => $bail->lease->dueDay,
            'periodicity' => $bail->lease->periodicity->value,
            'billing_timing' => $bail->lease->billingTiming->value,
            'payment_method' => $bail->paymentMethod,
            'revision_index' => $bail->revisionIndex,
            'signed_on' => $bail->lease->signedOn,
            'has_signed_file' => $bail->hasSignedFile,
            'notice' => $bail->lease->noticeReceivedOn === null ? null : [
                'received_on' => $bail->lease->noticeReceivedOn,
                'departure_on' => $bail->lease->noticeDepartureOn,
                'given_by' => $bail->noticeGivenBy,
                'months' => $bail->noticeMonths,
            ],
            'deposit_held' => $detail->depositHeld === null ? null : Amount::of($detail->depositHeld),
            'last_payment' => $position?->lastPaidOn === null ? null : ['received_on' => $position->lastPaidOn, 'amount' => $position->lastAmount === null ? null : Amount::of($position->lastAmount)],
            'next_due' => $position?->nextDueOn === null ? null : ['due_date' => $position->nextDueOn, 'amount' => $position->nextAmount === null ? null : Amount::of($position->nextAmount)],
            'installments' => [
                'total' => $detail->installments['total'],
                'paid' => $detail->installments['paid'],
                'unpaid' => $bail->debt === null ? 0 : $bail->debt->installments,
                'settled_on' => (object) $detail->installments['settled_on'],
            ],
            'counts' => $detail->counts,
        ]]);
    }
}
