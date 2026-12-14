<?php

declare(strict_types=1);

namespace App\Modules\OwnerFunds\Data;

use Carbon\CarbonImmutable;

final readonly class PayoutBatchViewData
{
    /**
     * @param  list<PayoutLineData>  $lines
     */
    public function __construct(
        public string $id,
        public ?string $number,
        public string $status,
        public int $lockVersion,
        public bool $secondApproverRequired,
        public CarbonImmutable $createdAt,
        public ?CarbonImmutable $validatedAt,
        public array $lines,
    ) {}
}
