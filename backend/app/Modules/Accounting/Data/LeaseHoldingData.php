<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use Money\Money;

final readonly class LeaseHoldingData
{
    /**
     * @param  string|null  $mandantPartyId  mandant des appels du bail
     * @param  Money  $advances  trop-perçus sans créance, nets des imputations
     * @param  string|null  $lastEntryOn  Y-m-d, dernier mouvement de dépôt ou d'avance
     */
    public function __construct(
        public string $leaseId,
        public ?string $mandantPartyId,
        public Money $deposits,
        public Money $advances,
        public ?string $lastEntryOn,
    ) {}
}
