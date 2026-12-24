<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ReportReason;

final readonly class NewAgencyReportData
{
    public function __construct(
        public ReportReason $reason,
        public ?string $details,
    ) {}
}
