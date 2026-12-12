<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Data\DebtorData;
use App\Modules\Recovery\Data\DebtorsData;
use App\Modules\Recovery\Support\ApiShapes;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/**
 * @property DebtorsData $resource
 */
final class DebtorsResource extends JsonResource
{
    public function __construct(DebtorsData $debiteurs, private readonly CarbonImmutable $today)
    {
        parent::__construct($debiteurs);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_map(fn (DebtorData $d): array => [
            'party' => ['id' => $d->partyId, 'name' => $d->name],
            'outstanding' => ApiShapes::money($d->outstanding),
            'items' => $d->items,
            'oldest_due_date' => $d->oldestDueDate,
            'days_overdue' => (int) CarbonImmutable::parse($d->oldestDueDate)->diffInDays($this->today),
        ], $this->resource->debtors);
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        $d = $this->resource;
        $tranches = [];

        foreach ($d->buckets as $cle => $tranche) {
            $tranches[] = ['bucket' => $cle, 'outstanding' => ApiShapes::money($tranche['outstanding']), 'items' => $tranche['items']];
        }

        return ['meta' => [
            'as_of' => $this->today->toDateString(),
            'total' => ApiShapes::money($d->total),
            'items' => $d->items,
            'buckets' => $tranches,
            'unassigned' => ['items' => $d->unassignedItems, 'outstanding' => ApiShapes::money($d->unassignedOutstanding)],
        ]];
    }
}
