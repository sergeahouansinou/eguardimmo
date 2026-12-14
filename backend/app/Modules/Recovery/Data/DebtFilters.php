<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Data;

use App\Modules\Recovery\Enums\DebtTab;
use App\Modules\Recovery\Enums\NextStep;

final readonly class DebtFilters
{
    public function __construct(
        public DebtTab $tab,
        public ?string $term,
        public string $termIn,
        public ?int $ageMin,
        public ?int $ageMax,
        public ?int $amountMin,
        public ?int $amountMax,
        public ?string $propertyId,
        public ?string $mandantPartyId,
        public ?string $lastReminder,
        public ?NextStep $nextStep,
        public string $sort,
        public string $direction,
        public int $page,
        public int $perPage,
    ) {}
}
