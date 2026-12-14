<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Data\DebtorAccountData;
use App\Modules\Recovery\Data\DebtorLeaseData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Data\TimelineEntryData;
use App\Modules\Recovery\Support\Aging;
use App\Modules\Recovery\Support\ApiShapes;
use App\Modules\Recovery\Support\DebtRowShape;
use App\Modules\Rent\Enums\PaymentMethod;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property DebtorAccountData $resource
 */
final class DebtorAccountResource extends JsonResource
{
    public function __construct(DebtorAccountData $compte, private readonly CarbonImmutable $today)
    {
        parent::__construct($compte);
    }

    /**
     * @return array<string, mixed>
     */
    public function toArray(Request $request): array
    {
        $c = $this->resource;
        $anciennes = [];
        $dernier = null;
        $prochaine = null;
        $alHeure = 0;
        $echues = 0;

        foreach ($c->leases as $bail) {
            $position = $bail->standing;

            if ($bail->row->line->oldestDueDate !== null) {
                $anciennes[] = $bail->row->line->oldestDueDate;
            }

            if ($position->lastPaidOn !== null && ($dernier === null || $position->lastPaidOn > $dernier['received_on'])) {
                $dernier = $this->payment($position->lastAmount, $position->lastPaidOn, $position->lastMethod);
            }

            if ($position->nextDueOn !== null && ($prochaine === null || $position->nextDueOn < $prochaine['due_date'])) {
                $prochaine = $this->next($position->nextDueOn, $position->nextAmount);
            }

            $alHeure += $position->paidOnTime;
            $echues += $position->fallenDue;
        }

        $ancienne = $anciennes === [] ? null : min($anciennes);

        return [
            'party' => ['id' => $c->partyId, 'name' => $c->partyName],
            'has_account' => $c->hasAccount,
            'tenant_since' => $c->since,
            'balance_due' => ApiShapes::money($c->balanceDue),
            'oldest_due_date' => $ancienne,
            'days_overdue' => $ancienne === null ? null : Aging::days($ancienne, $this->today),
            'last_payment' => $dernier,
            'next_installment' => $prochaine,
            'on_time' => ['on_time' => $alHeure, 'total' => $echues],
            'leases' => array_map(fn (DebtorLeaseData $b): array => $this->lease($b), $c->leases),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    private function lease(DebtorLeaseData $b): array
    {
        $position = $b->standing;

        return [
            ...DebtRowShape::of($b->row, $this->today),
            'receivables' => array_map(fn (Receivable $i): array => [
                'type' => $i->type->value,
                'item_id' => $i->id,
                'reference' => $i->reference,
                'period' => $i->periodStart === null ? null : ['start' => $i->periodStart, 'end' => $i->periodEnd],
                'issued_on' => $i->issuedOn,
                'due_date' => $i->dueDate,
                'days_overdue' => Aging::days($i->dueDate, $this->today),
                'total' => ApiShapes::money($i->total),
                'outstanding' => ApiShapes::money($i->outstanding),
                'rent' => isset($b->components[$i->id]) ? ApiShapes::money($b->components[$i->id]['rent']) : null,
                'charges' => isset($b->components[$i->id]) ? ApiShapes::money($b->components[$i->id]['charges']) : null,
            ], $b->row->line->receivables),
            'rent' => $position->rent === null || $position->charges === null ? null : [
                'rent' => ApiShapes::money($position->rent),
                'charges' => ApiShapes::money($position->charges),
            ],
            'last_payment' => $position->lastPaidOn === null ? null : $this->payment($position->lastAmount, $position->lastPaidOn, $position->lastMethod),
            'next_installment' => $position->nextDueOn === null ? null : $this->next($position->nextDueOn, $position->nextAmount),
            'on_time' => ['on_time' => $position->paidOnTime, 'total' => $position->fallenDue],
            'deposit_held' => ApiShapes::money($b->depositHeld),
            'guarantors' => $b->guarantors,
            'insured_until' => $b->insuredUntil,
            'timeline' => array_map(fn (TimelineEntryData $e): array => [
                'kind' => $e->kind,
                'date' => $e->date,
                'type' => $e->type,
                'amount' => $e->amount === null ? null : ApiShapes::money($e->amount),
                'note' => $e->note,
                'reference' => $e->reference,
                'author' => $e->author,
            ], $b->timeline),
        ];
    }

    /**
     * @return array{amount: array{amount: int, currency: string}|null, received_on: string, method: string|null}
     */
    private function payment(?Money $montant, string $recuLe, ?PaymentMethod $moyen): array
    {
        return ['amount' => $montant === null ? null : ApiShapes::money($montant), 'received_on' => $recuLe, 'method' => $moyen?->value];
    }

    /**
     * @return array{due_date: string, amount: array{amount: int, currency: string}|null}
     */
    private function next(string $echeance, ?Money $montant): array
    {
        return ['due_date' => $echeance, 'amount' => $montant === null ? null : ApiShapes::money($montant)];
    }
}
