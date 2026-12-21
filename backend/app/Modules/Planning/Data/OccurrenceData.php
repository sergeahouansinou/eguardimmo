<?php

declare(strict_types=1);

namespace App\Modules\Planning\Data;

use App\Modules\Planning\Enums\EventKind;
use App\Modules\Planning\Enums\Recurrence;
use App\Modules\Planning\Enums\VisitStatus;
use Carbon\CarbonImmutable;

final readonly class OccurrenceData
{
    /**
     * @param  list<array{user_id: string|null, party_id: string|null, name: string|null}>  $attendees
     * @param  list<array{id: string, name: string}>  $tenants
     */
    public function __construct(
        public string $eventId,
        public string $occurrenceOn,
        public EventKind $kind,
        public string $title,
        public ?string $startTime,
        public ?string $timezone,
        public ?CarbonImmutable $startsAt,
        public Recurrence $recurrence,
        public ?string $propertyId,
        public ?string $unitId,
        public ?string $leaseId,
        public ?string $propertyName = null,
        public ?string $unitReference = null,
        public array $attendees = [],
        public array $tenants = [],
        public ?int $durationMinutes = null,
        public ?VisitStatus $visitStatus = null,
        public ?string $prospectName = null,
    ) {}
}
