<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

final readonly class MandantPayoutHistoryData
{
    /**
     * @param  list<MandantPayoutData>  $items  les plus récents d'abord
     */
    public function __construct(public int $total, public array $items) {}
}
