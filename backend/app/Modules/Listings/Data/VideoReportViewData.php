<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\VideoReportReason;
use Carbon\CarbonImmutable;

final readonly class VideoReportViewData
{
    public function __construct(
        public string $id,
        public VideoReportReason $reason,
        public CarbonImmutable $createdAt,
    ) {}
}
