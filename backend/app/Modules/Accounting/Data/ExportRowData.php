<?php

declare(strict_types=1);

namespace App\Modules\Accounting\Data;

use App\Modules\Accounting\Enums\ExportRowKind;
use Carbon\CarbonImmutable;
use Money\Money;

final readonly class ExportRowData
{
    /**
     * @param  list<string|Money|CarbonImmutable|null>  $cells  une cellule par colonne ; une ligne de titre n'en porte qu'une
     * @param  ?string  $group  libellé du groupe (tiers), repris en première colonne du CSV
     */
    public function __construct(
        public ExportRowKind $kind,
        public array $cells,
        public ?string $group = null,
    ) {}
}
