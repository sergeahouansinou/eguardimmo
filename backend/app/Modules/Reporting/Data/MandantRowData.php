<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Parties\Data\PartyContactCardData;
use Money\Money;

final readonly class MandantRowData
{
    /**
     * @param  string  $state  `active`, `to_renew`, `draft` ou `archived`
     * @param  list<string>  $mandateStates  situation de chacun de ses mandats
     * @param  MandateRecordData  $mainMandate  mandat en cours qui échoit le premier, sinon le plus récent
     * @param  list<AgencyUnitData>  $units  lots des mandats en cours
     * @param  Money|null  $payable  null quand les fonds des mandants ne sont pas actifs
     */
    public function __construct(
        public PartyContactCardData $party,
        public string $state,
        public array $mandateStates,
        public int $runningCount,
        public MandateRecordData $mainMandate,
        public string $endDate,
        public array $units,
        public Money $monthlyRent,
        public ?Money $payable,
        public ?Money $debt,
        public ?string $ibanLast4,
        public ?int $payoutDay,
    ) {}
}
