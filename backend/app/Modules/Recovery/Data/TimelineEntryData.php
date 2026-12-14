<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use Money\Money;

final readonly class TimelineEntryData
{
    /**
     * @param  'due'|'act'|'reminder'  $kind
     * @param  string  $date  Y-m-d
     * @param  string  $type  type de créance (`installment`, `invoice`), type d'acte, ou `reminder`
     */
    public function __construct(
        public string $kind,
        public string $date,
        public string $type,
        public ?Money $amount = null,
        public ?string $note = null,
        public ?string $reference = null,
        public ?string $author = null,
    ) {}
}
