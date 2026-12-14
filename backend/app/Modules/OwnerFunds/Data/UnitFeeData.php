<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

final readonly class UnitFeeData
{
    /**
     * Montants en unités mineures. `net`, `tax` et `uncollectedFees` sont nuls quand le barème ne dit pas sa base.
     *
     * @param  string|null  $collectedOn  Y-m-d, dernier encaissement de la période
     * @param  int|null  $net  part du lot dans les honoraires du mandat, au prorata de sa base encaissée
     * @param  int|null  $uncollectedFees  honoraires TTC estimés sur l'appelé non encaissé (pourcentage seul)
     */
    public function __construct(
        public string $unitId,
        public int $called,
        public int $collected,
        public ?string $collectedOn,
        public ?int $net,
        public ?int $tax,
        public ?int $uncollectedFees,
    ) {}
}
