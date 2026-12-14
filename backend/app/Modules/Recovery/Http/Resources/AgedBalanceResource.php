<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Data\AgedBalanceData;
use App\Modules\Recovery\Data\DebtRowData;
use App\Modules\Recovery\Queries\AgedBalance;
use App\Modules\Recovery\Support\Aging;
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
        return array_map(fn (DebtRowData $r): array => $this->row($r), $this->resource->rows);
    }

    /**
     * @return array<string, mixed>
     */
    private function row(DebtRowData $r): array
    {
        $ligne = $r->line;
        $suivi = $r->followUp;
        $tranches = array_fill_keys(array_keys(Aging::BUCKETS), new Money(0, $ligne->outstanding->getCurrency()));

        foreach ($ligne->receivables as $creance) {
            $cle = AgedBalance::trancheDe($creance, $this->today);
            $tranches[$cle] = $tranches[$cle]->add($creance->outstanding);
        }

        return [
            'party' => ['id' => $ligne->partyId, 'name' => $r->partyName],
            'lease' => ['id' => $ligne->leaseId, 'reference' => $r->leaseReference],
            'unit' => $r->unit === null ? null : [
                'id' => $r->unit->id,
                'reference' => $r->unit->reference,
                'address' => $r->unit->address,
                'property' => ['id' => $r->unit->propertyId, 'name' => $r->unit->propertyName],
            ],
            'mandant' => $r->mandantPartyId === null ? null : ['party_id' => $r->mandantPartyId, 'name' => $r->mandantName],
            'outstanding' => ApiShapes::money($ligne->outstanding),
            'not_due' => ApiShapes::money($ligne->notDue),
            'buckets' => array_map(fn (Money $m): array => ApiShapes::money($m), $tranches),
            'items' => count($ligne->receivables),
            'oldest_due_date' => $ligne->oldestDueDate,
            'days_overdue' => Aging::days((string) $ligne->oldestDueDate, $this->today),
            'last_payment_on' => $r->lastPaymentOn,
            'has_account' => $r->hasAccount,
            'reminders' => ['count' => $suivi->reminders, 'last_on' => $suivi->lastReminderOn],
            'next_step' => $suivi->nextStep?->value,
            'case' => $suivi->caseId === null ? null : [
                'id' => $suivi->caseId,
                'number' => $suivi->caseNumber,
                'status' => $suivi->caseStatus?->value,
                'last_act' => $suivi->lastActType === null ? null : ['type' => $suivi->lastActType->value, 'performed_on' => $suivi->lastActOn],
            ],
        ];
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
            'not_due' => ApiShapes::money($b->notDue),
        ]];
    }
}
