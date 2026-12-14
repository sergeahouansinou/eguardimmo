<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Properties\Data\PortfolioUnitData;

/**
 * Un lot et ses faits du jour ; loyer et dette sont portés par le seul lot principal du bail, jamais par ses annexes.
 */
final readonly class PortfolioRowData
{
    /**
     * @param  array<string, string>  $tenants  nom par identifiant de partie
     */
    public function __construct(
        public PortfolioUnitData $unit,
        public ?LeaseData $lease,
        public bool $isMainUnit,
        public array $tenants,
        public ?PortfolioMandateData $mandate,
        public ?PortfolioRentData $rent,
        public ?PortfolioDebtData $debt,
        public bool $underNotice,
    ) {}

    public function occupancy(): string
    {
        return match (true) {
            $this->lease === null => 'vacant',
            $this->underNotice => 'notice',
            default => 'rented',
        };
    }

    public function state(): string
    {
        return match (true) {
            $this->debt !== null => 'debt',
            $this->lease === null => 'vacant',
            $this->underNotice => 'notice',
            default => 'up_to_date',
        };
    }

    public function letting(): ?LettingKind
    {
        return $this->lease === null ? null : LettingKind::fromRegime($this->lease->regimeKey);
    }
}
