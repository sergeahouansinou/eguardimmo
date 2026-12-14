<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support\Agency;

use App\Modules\Mandates\Data\MandateSpanData;

/**
 * Lots sous mandat d'une période, déjà filtrés : à quel mandant rattacher un fait daté d'un lot.
 */
final readonly class MandateScope
{
    /** @var array<string, list<MandateSpanData>> */
    private array $parLot;

    /**
     * @param  list<MandateSpanData>  $couvertures
     */
    public function __construct(array $couvertures)
    {
        $parLot = [];

        foreach ($couvertures as $c) {
            $parLot[$c->unitId][] = $c;
        }

        $this->parLot = $parLot;
    }

    /**
     * @return list<string>
     */
    public function unitIds(): array
    {
        return array_keys($this->parLot);
    }

    /**
     * Mandant du lot pour ce mois (`Y-m`) ; en cas de changement dans le mois, le mandat le plus récent.
     */
    public function mandantForMonth(string $unitId, string $month): ?string
    {
        $retenu = null;

        foreach ($this->parLot[$unitId] ?? [] as $c) {
            if ($c->from <= $month.'-31' && $c->to >= $month.'-01' && ($retenu === null || $c->from > $retenu->from)) {
                $retenu = $c;
            }
        }

        return $retenu?->mandantPartyId;
    }

    /**
     * @return list<string>
     */
    public function unitsOn(string $date): array
    {
        return array_keys(array_filter($this->parLot, fn (array $cs): bool => array_any($cs, fn (MandateSpanData $c): bool => $c->from <= $date && $c->to >= $date)));
    }

    /**
     * @return array<string, int> nombre de lots distincts couverts sur la période, par mandant
     */
    public function unitCounts(string $from, string $to): array
    {
        $lots = [];

        foreach ($this->parLot as $unitId => $couvertures) {
            foreach ($couvertures as $c) {
                if ($c->from <= $to && $c->to >= $from) {
                    $lots[$c->mandantPartyId][$unitId] = true;
                }
            }
        }

        return array_map(count(...), $lots);
    }
}
