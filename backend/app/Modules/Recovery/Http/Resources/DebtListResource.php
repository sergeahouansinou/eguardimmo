<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Http\Resources;

use App\Modules\Recovery\Data\DebtPageData;
use App\Modules\Recovery\Data\DebtRowData;
use App\Modules\Recovery\Data\Receivable;
use App\Modules\Recovery\Support\Aging;
use App\Modules\Recovery\Support\ApiShapes;
use App\Modules\Recovery\Support\DebtRowShape;
use Carbon\CarbonImmutable;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;
use Money\Money;

/**
 * @property DebtPageData $resource
 */
final class DebtListResource extends JsonResource
{
    public function __construct(DebtPageData $page, private readonly CarbonImmutable $today)
    {
        parent::__construct($page);
    }

    /**
     * @return list<array<string, mixed>>
     */
    public function toArray(Request $request): array
    {
        return array_map(fn (DebtRowData $r): array => DebtRowShape::of($r, $this->today), $this->resource->rows);
    }

    /**
     * @return array<string, mixed>
     */
    public function with(Request $request): array
    {
        $p = $this->resource;
        $mandants = [];
        $immeubles = [];

        foreach ($p->current as $rangee) {
            if ($rangee->mandantPartyId !== null) {
                $mandants[$rangee->mandantPartyId] = ['party_id' => $rangee->mandantPartyId, 'name' => $rangee->mandantName];
            }

            if ($rangee->unit !== null) {
                $immeubles[$rangee->unit->propertyId] = ['id' => $rangee->unit->propertyId, 'name' => $rangee->unit->propertyName];
            }
        }

        usort($mandants, fn (array $a, array $b): int => strcasecmp((string) $a['name'], (string) $b['name']));
        usort($immeubles, fn (array $a, array $b): int => strcasecmp($a['name'], $b['name']));

        return ['meta' => [
            'as_of' => $this->today->toDateString(),
            'page' => $p->page,
            'per_page' => $p->perPage,
            'total' => $p->matching,
            'total_outstanding' => ApiShapes::money($p->matchingOutstanding),
            'tabs' => $p->tabs,
            'summary' => [
                'total' => ApiShapes::money($p->book->total),
                'debts' => count($p->current),
                'tenants' => count(array_unique(array_map(fn (DebtRowData $r): string => $r->line->partyId, $p->current))),
                'mandants' => count($mandants),
                'buckets' => $this->parts('bucket', Aging::GROUPS),
                'distribution' => $this->parts('segment', Aging::SEGMENTS),
                'unassigned' => ['items' => $p->book->unassignedItems, 'outstanding' => ApiShapes::money($p->book->unassignedOutstanding)],
            ],
            'choices' => ['mandants' => $mandants, 'properties' => $immeubles],
        ]];
    }

    /**
     * Reste dû, créances et dettes concernées par tranche d'ancienneté de l'échéance.
     *
     * @param  non-empty-array<string, int>  $limits
     * @return list<array<string, mixed>>
     */
    private function parts(string $name, array $limits): array
    {
        $zero = new Money(0, $this->resource->book->total->getCurrency());
        $parTranche = [];

        foreach ($this->resource->book->overdue as $creance) {
            $parTranche[$this->keyOf($creance, $limits)][] = $creance;
        }

        $sortie = [];

        foreach (array_keys($limits) as $cle) {
            $creances = $parTranche[$cle] ?? [];
            $reste = $zero;
            $dettes = [];

            foreach ($creances as $creance) {
                $reste = $reste->add($creance->outstanding);

                if ($creance->partyId !== null) {
                    $dettes[$creance->partyId.'|'.$creance->leaseId] = true;
                }
            }

            $sortie[] = [$name => $cle, 'outstanding' => ApiShapes::money($reste), 'items' => count($creances), 'debts' => count($dettes)];
        }

        return $sortie;
    }

    /**
     * @param  non-empty-array<string, int>  $limits
     */
    private function keyOf(Receivable $creance, array $limits): string
    {
        return Aging::keyOf(Aging::days($creance->dueDate, $this->today), $limits);
    }
}
