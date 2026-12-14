<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Parties\PublicApi\PartyLinks;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Recovery\Data\DebtLineData;
use App\Modules\Recovery\Data\DebtRowData;
use Carbon\CarbonImmutable;

/**
 * Décrit des lignes de dette (bail, lot, mandant qui couvre le lot, dernier encaissement, suivi) en un nombre fixe de requêtes.
 */
final readonly class DebtRows
{
    public function __construct(
        private PartyDirectory $parties,
        private PartyLinks $comptes,
        private LeaseDirectory $baux,
        private UnitDirectory $lots,
        private MandateDirectory $mandats,
        private LedgerReader $grandLivre,
        private OrganizationDirectory $organisations,
        private DebtFollowUps $suivis,
    ) {}

    /**
     * @param  list<DebtLineData>  $lines
     * @return list<DebtRowData> dans l'ordre des lignes
     */
    public function of(array $lines, CarbonImmutable $asOf, bool $historical = false): array
    {
        if ($lines === []) {
            return [];
        }

        $baux = [];

        foreach ($this->baux->findMany(array_values(array_unique(array_map(fn (DebtLineData $l): string => $l->leaseId, $lines)))) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $lotDuBail = [];

        foreach ($baux as $id => $bail) {
            $principal = array_values(array_filter($bail->units, fn ($u): bool => $u->isMain))[0] ?? $bail->units[0] ?? null;
            $lotDuBail[$id] = $principal?->unitId;
        }

        $idsLots = array_values(array_unique(array_filter($lotDuBail)));
        $lots = $idsLots === [] ? [] : $this->lots->findMany($idsLots);
        $couvertures = $idsLots === [] ? [] : $this->mandats->coveringUnits($idsLots, $asOf);
        $idsParties = array_values(array_unique(array_map(fn (DebtLineData $l): string => $l->partyId, $lines)));
        $mandants = array_values(array_unique(array_map(fn ($c): string => $c->mandantPartyId, $couvertures)));
        $noms = $this->parties->findMany(array_values(array_unique([...$idsParties, ...$mandants])));
        $rattaches = $this->comptes->accountsOf($idsParties);
        $paiements = $this->grandLivre->lastPayments(array_keys($baux), $this->organisations->currency(), $asOf);
        $suivis = $this->suivis->of($lines, $asOf, $historical);
        $rangees = [];

        foreach ($lines as $rang => $ligne) {
            $idLot = $lotDuBail[$ligne->leaseId] ?? null;
            $couverture = $idLot === null ? null : ($couvertures[$idLot] ?? null);

            $rangees[] = new DebtRowData(
                line: $ligne,
                partyName: ($noms[$ligne->partyId] ?? null)?->displayName,
                leaseReference: $baux[$ligne->leaseId]->reference,
                unit: $idLot === null ? null : ($lots[$idLot] ?? null),
                mandantPartyId: $couverture?->mandantPartyId,
                mandantName: $couverture === null ? null : ($noms[$couverture->mandantPartyId] ?? null)?->displayName,
                lastPaymentOn: $paiements[$ligne->leaseId] ?? null,
                hasAccount: isset($rattaches[$ligne->partyId]),
                followUp: $suivis[$rang],
            );
        }

        return $rangees;
    }
}
