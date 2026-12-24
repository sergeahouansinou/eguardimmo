<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\ServiceStatus;
use App\Modules\Planning\Enums\ServiceType;
use Carbon\CarbonInterface;

final readonly class ServiceViewData
{
    /**
     * @param  list<int>  $recurrenceDays
     */
    public function __construct(
        public string $id,
        public int $number,
        public string $name,
        public ServiceType $type,
        public ServiceStatus $status,
        public string $startTime,
        public string $endTime,
        public string $color,
        public array $recurrenceDays,
        public ?string $description,
        public int $assignmentsCount,
        public PersonData $createdBy,
        public ?CarbonInterface $publishedAt,
        public ?CarbonInterface $createdAt,
    ) {}

    public function reference(): string
    {
        return sprintf('SRV-%04d', $this->number);
    }
}
