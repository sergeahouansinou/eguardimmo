<?php

declare(strict_types=1);

namespace App\Modules\Leases\Data;

final readonly class ConvertedAmountData
{
    /**
     * @param  int  $minor  unités mineures de la devise
     * @param  bool  $rounded  vrai si des décimales non représentables ont été arrondies au plus proche
     */
    public function __construct(
        public int $minor,
        public bool $rounded,
    ) {}
}
