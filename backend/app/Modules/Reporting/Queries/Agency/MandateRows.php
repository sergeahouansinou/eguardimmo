<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Mandates\Data\MandateRecordData;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Data\MandateRowData;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\MandateState;
use Carbon\CarbonImmutable;

/**
 * Compose une ligne par mandat : le nombre de requêtes ne dépend pas de leur nombre.
 */
final readonly class MandateRows
{
    public function __construct(
        private MandateDirectory $mandats,
        private PartyDirectory $parties,
        private LettingFacts $locations,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return list<MandateRowData>
     */
    public function all(CarbonImmutable $jour): array
    {
        $mandats = $this->mandats->records();

        if ($mandats === []) {
            return [];
        }

        $cartes = $this->parties->contactCards(array_map(fn (MandateRecordData $m): string => $m->mandantPartyId, $mandats));
        $idsLots = array_merge(...array_map(fn (MandateRecordData $m): array => MandateState::unitIds($m, $jour), $mandats));
        $faits = $this->locations->of(array_values(array_unique($idsLots)), $jour);
        $devise = $this->organisations->currency();

        return array_map(function (MandateRecordData $mandat) use ($cartes, $faits, $devise, $jour): MandateRowData {
            $lots = array_values(array_filter(array_map(fn (string $id): ?AgencyUnitData => $faits[$id] ?? null, MandateState::unitIds($mandat, $jour))));

            return new MandateRowData(
                mandate: $mandat,
                state: MandateState::of($mandat, $jour),
                mandant: $cartes[$mandat->mandantPartyId],
                units: $lots,
                monthlyRent: Amount::sum(array_map(fn (AgencyUnitData $l) => $l->rent, $lots), $devise),
                fee: MandateState::fee($mandat, $jour),
                payoutDay: MandateState::term($mandat, $jour)?->payoutDay,
                endDate: MandateState::endDate($mandat),
            );
        }, $mandats);
    }
}
