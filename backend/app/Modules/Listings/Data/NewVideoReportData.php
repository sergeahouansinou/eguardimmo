<?php

declare(strict_types=1);

namespace App\Modules\Listings\Data;

use App\Modules\Listings\Enums\VideoReportReason;

final readonly class NewVideoReportData
{
    public function __construct(
        public VideoReportReason $reason,
        public ?string $details,
    ) {}
}
