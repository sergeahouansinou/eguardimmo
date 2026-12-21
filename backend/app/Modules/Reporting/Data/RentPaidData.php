<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class RentPaidData
{
    /**
     * @param  int  $rent  unités mineures
     * @param  int  $charges  unités mineures
     * @param  int  $total  unités mineures, imputations retenues
     * @param  list<array{received_on: string, method: string, period_start: string, period_end: string, rent: int, charges: int, total: int}>  $lines
     */
    public function __construct(
        public int $rent,
        public int $charges,
        public int $total,
        public array $lines,
    ) {}
}
