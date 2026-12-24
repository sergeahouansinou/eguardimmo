<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Data;

final readonly class StatsData
{
    /**
     * @param  array<string, int>  $byStatus
     * @param  array<string, int>  $byType
     */
    public function __construct(
        public string $date,
        public array $byStatus,
        public array $byType,
        public int $total,
        public int $done,
        public int $completionRate,
        public int $doneVersusPreviousDay,
        public ?int $averageDurationMinutes,
    ) {}
}
