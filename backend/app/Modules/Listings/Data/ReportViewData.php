<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\ReportReason;
use App\Modules\Listings\Enums\ReportTarget;
use Carbon\CarbonImmutable;

final readonly class ReportViewData
{
    public function __construct(
        public string $id,
        public ReportTarget $target,
        public ReportReason $reason,
        public CarbonImmutable $createdAt,
    ) {}
}
