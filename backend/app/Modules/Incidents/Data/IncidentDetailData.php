<?php

declare(strict_types=1);

namespace App\Modules\Incidents\Data;

final readonly class IncidentDetailData
{
    /**
     * @param  array{line1: string, line2: ?string, postal_code: string, city: string, country: string}|null  $address
     * @param  list<IncidentTaskViewData>  $tasks
     */
    public function __construct(
        public IncidentViewData $incident,
        public ?array $address,
        public array $tasks,
    ) {}
}
