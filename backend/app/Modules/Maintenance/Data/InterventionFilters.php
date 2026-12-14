<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Data;

use App\Modules\Maintenance\Enums\InterventionTab;

final readonly class InterventionFilters
{
    /**
     * @param  ?string  $searchIn  null : référence et sujet seulement
     * @param  ?int  $page  pagination numérotée ; null garde la pagination par curseur
     */
    public function __construct(
        public ?string $status,
        public ?string $priority,
        public ?string $unitId,
        public ?string $supplierPartyId,
        public ?string $origin,
        public bool $overdue,
        public ?string $search,
        public ?string $dueFrom,
        public ?string $dueTo,
        public ?string $cursor,
        public int $perPage,
        public ?InterventionTab $tab = null,
        public ?string $searchIn = null,
        public ?string $propertyId = null,
        public ?string $leaseId = null,
        public ?int $page = null,
        public string $sort = 'priority',
    ) {}
}
