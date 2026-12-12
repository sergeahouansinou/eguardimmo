<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Data\AgedBalanceData;
use App\Modules\Recovery\Data\AgedBalanceRowData;
use App\Modules\Recovery\Support\ApiShapes;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property AgedBalanceData $resource
 */
final class AgedBalanceResource extends JsonResource
{
    public function __construct(AgedBalanceData $balance, private readonly CarbonImmutable $today)
    {
        parent::__construct($balance);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_map(fn (AgedBalanceRowData $r): array => [
            'party' => ['id' => $r->partyId, 'name' => $r->partyName],
            'lease' => ['id' => $r->leaseId, 'reference' => $r->leaseReference],
            'unit' => $r->unitId === null ? null : [
                'id' => $r->unitId,
                'reference' => $r->unitReference,
                'property' => ['id' => $r->propertyId, 'name' => $r->propertyName],
            ],
            'mandant' => $r->mandantPartyId === null ? null : ['party_id' => $r->mandantPartyId, 'name' => $r->mandantName],
            'outstanding' => ApiShapes::money($r->outstanding),
            'buckets' => array_map(fn (Money $m): array => ApiShapes::money($m), $r->buckets),
            'items' => $r->items,
            'oldest_due_date' => $r->oldestDueDate,
            'days_overdue' => (int) CarbonImmutable::parse($r->oldestDueDate)->diffInDays($this->today),
            'last_payment_on' => $r->lastPaymentOn,
            'case' => $r->caseId === null ? null : [
                'id' => $r->caseId,
                'number' => $r->caseNumber,
                'status' => $r->caseStatus?->value,
                'last_act' => $r->lastActType === null ? null : ['type' => $r->lastActType->value, 'performed_on' => $r->lastActOn],
            ],
        ], $this->resource->rows);
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        $b = $this->resource;
        $tranches = [];

        foreach ($b->buckets as $cle => $tranche) {
            $tranches[] = ['bucket' => $cle, 'outstanding' => ApiShapes::money($tranche['outstanding']), 'items' => $tranche['items']];
        }

        return ['meta' => [
            'as_of' => $this->today->toDateString(),
            'total' => ApiShapes::money($b->total),
            'items' => $b->items,
            'buckets' => $tranches,
            'unassigned' => ['items' => $b->unassignedItems, 'outstanding' => ApiShapes::money($b->unassignedOutstanding)],
        ]];
    }
}
