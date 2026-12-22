<?php

declare(strict_types=1);

namespace App\Modules\Housekeeping\Data;

use App\Modules\Housekeeping\Enums\CleaningType;
use App\Modules\Housekeeping\Enums\Priority;

final readonly class NewTaskData
{
    /**
     * @param  list<string>  $items  libellés de la checklist, dans l'ordre
     */
    public function __construct(
        public string $propertyId,
        public ?string $unitId,
        public CleaningType $cleaningType,
        public Priority $priority,
        public string $scheduledOn,
        public ?string $assigneeUserId,
        public array $items,
        public ?string $notes,
        public ?string $clientId,
    ) {}
}
