<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Data;

use App\Modules\Leases\Data\LeaseData;
use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Leases\Enums\LettingKind;
use App\Modules\Mandates\Data\MandateCoverageData;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Properties\Data\UnitData;
use App\Modules\Rent\Data\PayerStandingData;
use App\Modules\Rent\Data\UnpaidInstallmentData;

/**
 * Un bail et tout ce que les listes de l'agence en montrent à une date.
 */
final readonly class LeaseCardData
{
    /**
     * @param  ?string  $effectiveEnd  Y-m-d, exclu : le plus proche du terme et du départ préavisé
     * @param  list<TenancyLineData>  $lines  toutes les lignes de parties, sorties comprises
     * @param  array<string, PartyContactCardData>  $tenants  locataires à la date de référence du bail
     * @param  array<string, PartyContactCardData>  $guarantors
     * @param  list<UnpaidInstallmentData>  $unpaid
     * @param  'covered'|'missing'|'expired'|'not_required'  $insurance
     */
    public function __construct(
        public LeaseData $lease,
        public LeasePhase $phase,
        public ?LettingKind $letting,
        public ?string $effectiveEnd,
        public ?UnitData $unit,
        public array $lines,
        public array $tenants,
        public array $guarantors,
        public ?MandateCoverageData $mandate,
        public ?PartyContactCardData $mandant,
        public ?PortfolioRentData $rent,
        public array $unpaid,
        public ?AgencyDebtData $debt,
        public ?PayerStandingData $standing,
        public string $insurance,
        public ?string $insuredUntil,
        public ?string $paymentMethod,
        public int $durationMonths,
        public bool $tacitRenewal,
        public ?string $revisionIndex,
        public ?string $nextRevisionOn,
        public ?string $noticeGivenBy,
        public ?string $noticeReasonKey,
        public ?int $noticeMonths,
        public bool $hasSignedFile,
        public bool $isArchived,
    ) {}
}
