<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

use App\Modules\Mandates\Data\MandateFeeTermData;

final readonly class MandateFeePeriodData
{
    /**
     * @param  int  $lastMonthCalled  loyers et charges appelés le dernier mois de la période qui en porte
     * @param  string  $source  `statement` (relevés posés), `estimate` (barème appliqué à l'encaissé) ou `mixed`
     * @param  MandateFeeTermData|null  $term  barème au dernier jour de la période
     * @param  list<UnitFeeData>  $units
     */
    public function __construct(
        public string $mandateId,
        public string $reference,
        public string $mandantPartyId,
        public int $called,
        public int $collected,
        public int $lastMonthCalled,
        public ?int $net,
        public ?int $tax,
        public ?int $uncollectedFees,
        public string $source,
        public ?MandateFeeTermData $term,
        public array $units,
    ) {}
}
