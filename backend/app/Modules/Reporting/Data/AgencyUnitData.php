<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Properties\Data\UnitData;
use Money\Money;

/**
 * Un lot confié et sa location du jour ; loyer et dette sont portés par le seul lot principal du bail.
 */
final readonly class AgencyUnitData
{
    /**
     * @param  array<string, string>  $tenants  nom par identifiant de partie
     */
    public function __construct(
        public UnitData $unit,
        public ?string $leaseId,
        public ?string $leaseReference,
        public array $tenants,
        public ?Money $rent,
        public ?AgencyDebtData $debt,
    ) {}
}
