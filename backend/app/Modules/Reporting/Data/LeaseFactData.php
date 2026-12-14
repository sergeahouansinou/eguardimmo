<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

final readonly class LeaseFactData
{
    /**
     * @param  array<string, mixed>  $jurisdictionData
     */
    public function __construct(
        public ?string $paymentMethod,
        public int $durationMonths,
        public bool $tacitRenewal,
        public array $jurisdictionData,
        public bool $hasSignedFile,
        public ?string $noticeGivenBy,
    ) {}
}
