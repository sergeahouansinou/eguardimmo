<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

use Carbon\CarbonImmutable;
use Money\Money;

final readonly class BillingInvoiceData
{
    public function __construct(
        public string $id,
        public ?string $number,
        public CarbonImmutable $issuedAt,
        public Money $total,
        public Money $tax,
        public string $status,
        public ?string $pdfUrl,
        public ?string $hostedUrl,
    ) {}
}
