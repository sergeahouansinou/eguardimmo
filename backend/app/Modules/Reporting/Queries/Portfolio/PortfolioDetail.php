<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Portfolio;

use App\Modules\Accounting\Enums\AccountRole;
use App\Modules\Accounting\Enums\SourceType;
use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\Enums\PaymentStatus;
use App\Modules\Reporting\Data\PortfolioDetailData;
use App\Modules\Reporting\Data\PortfolioRowData;
use App\Modules\Reporting\Support\Months;
use App\Modules\Reporting\Support\Reading;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

final readonly class PortfolioDetail
{
    public function __construct(
        private UnitDirectory $lots,
        private PortfolioRows $lignes,
        private LedgerAggregates $grandLivre,
        private LedgerReader $grandLivreBail,
        private OrganizationDirectory $organisations,
        private Reading $lecture,
    ) {}

    /**
     * Lève unit_not_found hors de l'organisation courante.
     */
    public function of(string $unitId, CarbonImmutable $jour): PortfolioDetailData
    {
        $ligne = $this->lignes->of([$this->lots->portfolioUnit($unitId)], $jour, unSeulLot: true)[0];
        [$mois, $debut, $fin] = Months::bounds(null, $jour);
        $bail = $ligne->isMainUnit ? $ligne->lease?->id : null;

        $devise = $ligne->rent === null ? $this->organisations->currency() : $ligne->rent->rent->getCurrency();

        return new PortfolioDetailData(
            row: $ligne,
            month: $mois,
            collected: $this->collected($ligne, $devise, $debut, $fin),
            depositHeld: $bail === null ? null : $this->grandLivreBail->depositBalance($bail, $devise, $jour),
            lastPaymentOn: $bail === null ? null : $this->lastPaymentOn($bail),
            counts: [
                'payments' => $bail === null ? 0 : $this->lecture->table('rent_payments')->where('lease_id', $bail)->count(),
                'documents' => $this->documents($unitId),
                'interventions' => $this->lecture->table('interventions')->where('unit_id', $unitId)->count(),
            ],
        );
    }

    private function collected(PortfolioRowData $ligne, Currency $devise, CarbonImmutable $debut, CarbonImmutable $fin): Money
    {
        $encaisse = new Money(0, $devise);

        if (! $ligne->isMainUnit) {
            return $encaisse;
        }

        foreach ($this->grandLivre->movements([AccountRole::TenantReceivable], $devise, $debut, $fin, null, [$ligne->unit->unit->id], [SourceType::Payment]) as $m) {
            $encaisse = $encaisse->add($m->credit)->subtract($m->debit);
        }

        return $encaisse;
    }

    private function lastPaymentOn(string $leaseId): ?string
    {
        $date = $this->lecture->table('rent_payments')->where('lease_id', $leaseId)->where('status', '!=', PaymentStatus::Cancelled->value)->max('received_on');

        return is_string($date) ? substr($date, 0, 10) : null;
    }

    private function documents(string $unitId): int
    {
        return $this->lecture->table('library_documents', 'd')
            ->join('stored_files as f', fn ($j) => $j->on('f.id', '=', 'd.stored_file_id')->on('f.organization_id', '=', 'd.organization_id'))
            ->whereNull('d.archived_at')->where('f.subject_type', 'unit')->where('f.subject_id', $unitId)
            ->count();
    }
}
