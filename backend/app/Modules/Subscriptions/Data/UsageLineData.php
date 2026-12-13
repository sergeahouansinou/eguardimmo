<?php

declare(strict_types=1);

namespace App\Modules\Subscriptions\Data;

final readonly class UsageLineData
{
    public function __construct(
        public string $feature,
        public int $used,
        public ?int $limit,
        public string $unit,
    ) {}
}
