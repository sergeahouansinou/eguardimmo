<?php

declare(strict_types=1);

namespace App\Modules\Banking\Data;

final readonly class BankingCountsData
{
    public function __construct(public int $unmatched, public int $suggested) {}
}
