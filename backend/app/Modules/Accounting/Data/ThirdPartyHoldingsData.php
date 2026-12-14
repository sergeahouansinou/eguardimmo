<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

final readonly class ThirdPartyHoldingsData
{
    /**
     * @param  list<LeaseHoldingData>  $leases  baux sous mandat qui portent un dépôt ou une avance
     * @param  array<string, string>  $mandantLastEntry  Y-m-d du dernier mouvement du compte de chaque mandant
     */
    public function __construct(public array $leases, public array $mandantLastEntry) {}
}
