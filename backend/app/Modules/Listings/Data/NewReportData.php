<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportTarget;

final readonly class NewReportData
{
    public function __construct(
        public ReportTarget $target,
        public ReportReason $reason,
        public ?string $details,
    ) {}
}
