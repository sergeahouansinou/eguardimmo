<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Mandates\Data\MandateCoverageData;

final readonly class PortfolioMandateData
{
    /**
     * @param  string  $endDate  dernier jour du mandat, inclus
     */
    public function __construct(
        public MandateCoverageData $coverage,
        public string $mandantName,
        public string $endDate,
        public bool $toRenew,
    ) {}
}
