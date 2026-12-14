<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

final readonly class PayoutRunData
{
    /**
     * Dernier lot qui porte un virement exécuté.
     *
     * @param  string  $executedOn  Y-m-d, dernière exécution du lot
     * @param  int  $total  net versé, en unités mineures
     */
    public function __construct(
        public string $batchId,
        public ?string $number,
        public string $executedOn,
        public int $count,
        public int $total,
    ) {}
}
