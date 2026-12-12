<?php

declare(strict_types=1);

namespace App\Modules\Recovery\Queries;

use App\Modules\Accounting\PublicApi\LedgerReader;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Mandates\PublicApi\MandateDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Recovery\Data\AgedBalanceData;
use App\Modules\Recovery\Data\AgedBalanceRowData;
use App\Modules\Recovery\Enums\CaseStatus;
use App\Modules\Recovery\Models\RecoveryAct;
use App\Modules\Recovery\Models\RecoveryCase;
use App\Modules\Recovery\Support\Receivables;
use Carbon\CarbonImmutable;
use Money\Currency;
use Money\Money;

/**
 * Balance âgée des locataires : reste dû échu par bail et par tranche d'ancienneté de l'échéance, avec le lot, l'immeuble,
 * le mandant qui couvre le lot, le dernier encaissement et le dossier de recouvrement en cours.
 */
final readonly class AgedBalance
{
    public const array TRANCHES = ['0_30' => 30, '31_60' => 60, '61_90' => 90, 'over_90' => PHP_INT_MAX];

    public function __construct(
        private Receivables $creances,
        private PartyDirectory $parties,
        private LeaseDirectory $baux,
        private UnitDirectory $lots,
        private MandateDirectory $mandats,
        private LedgerReader $grandLivre,
        private OrganizationDirectory $organisations,
        private int $lot = 500,
    ) {}

    public function of(CarbonImmutable $today): AgedBalanceData
    {
        $devise = $this->organisations->currency();
        $zero = new Money(0, $devise);
        $tranches = array_fill_keys(array_keys(self::TRANCHES), ['outstanding' => $zero, 'items' => 0]);
        /** @var array<string, array{party: string, lease: string, buckets: array<string, Money>, items: int, oldest: string}> $lignes */
        $lignes = [];
        $total = $zero;
        $nombre = 0;
        $sansPartie = 0;
        $resteSansPartie = $zero;
        $apres = null;

        do {
            $lues = $this->creances->overdue($today, null, $apres, $this->lot);

            foreach ($lues as $creance) {
                $total = $total->add($creance->outstanding);
                $nombre++;
                $tranche = self::trancheDe($creance->dueDate, $today);
                $tranches[$tranche] = ['outstanding' => $tranches[$tranche]['outstanding']->add($creance->outstanding), 'items' => $tranches[$tranche]['items'] + 1];

                if ($creance->partyId === null) {
                    $sansPartie++;
                    $resteSansPartie = $resteSansPartie->add($creance->outstanding);

                    continue;
                }

                $cle = $creance->partyId.'|'.$creance->leaseId;
                $ligne = $lignes[$cle] ?? ['party' => $creance->partyId, 'lease' => $creance->leaseId, 'buckets' => array_fill_keys(array_keys(self::TRANCHES), $zero), 'items' => 0, 'oldest' => $creance->dueDate];
                $ligne['buckets'][$tranche] = $ligne['buckets'][$tranche]->add($creance->outstanding);
                $ligne['items']++;
                $ligne['oldest'] = min($ligne['oldest'], $creance->dueDate);
                $lignes[$cle] = $ligne;
            }

            $apres = $lues === [] ? null : $lues[array_key_last($lues)]->id;
        } while ($lues !== []);

        return new AgedBalanceData($this->decrire(array_values($lignes), $devise, $today), $total, $nombre, $tranches, $sansPartie, $resteSansPartie);
    }

    /**
     * @param  list<array{party: string, lease: string, buckets: array<string, Money>, items: int, oldest: string}>  $lignes
     * @return list<AgedBalanceRowData>
     */
    private function decrire(array $lignes, Currency $devise, CarbonImmutable $today): array
    {
        if ($lignes === []) {
            return [];
        }

        $baux = [];

        foreach ($this->baux->findMany(array_values(array_unique(array_column($lignes, 'lease')))) as $bail) {
            $baux[$bail->id] = $bail;
        }

        $lotDuBail = [];

        foreach ($baux as $id => $bail) {
            $principal = array_values(array_filter($bail->units, fn ($u): bool => $u->isMain))[0] ?? $bail->units[0] ?? null;
            $lotDuBail[$id] = $principal?->unitId;
        }

        $idsLots = array_values(array_unique(array_filter($lotDuBail)));
        $lots = $idsLots === [] ? [] : $this->lots->findMany($idsLots);
        $couvertures = $idsLots === [] ? [] : $this->mandats->coveringUnits($idsLots, $today);
        $idsParties = array_values(array_unique(array_column($lignes, 'party')));
        $mandants = array_values(array_unique(array_map(fn ($c): string => $c->mandantPartyId, $couvertures)));
        $noms = $this->parties->findMany(array_values(array_unique([...$idsParties, ...$mandants])));
        $paiements = $this->grandLivre->lastPayments(array_keys($baux), $devise, $today);
        $suivis = $this->suivis(array_keys($baux));

        $rangees = [];

        foreach ($lignes as $ligne) {
            $idLot = $lotDuBail[$ligne['lease']] ?? null;
            $lot = $idLot === null ? null : ($lots[$idLot] ?? null);
            $couverture = $idLot === null ? null : ($couvertures[$idLot] ?? null);
            $suivi = $suivis[$ligne['lease']] ?? null;
            $reste = new Money(0, $devise);

            foreach ($ligne['buckets'] as $montant) {
                $reste = $reste->add($montant);
            }

            $rangees[] = new AgedBalanceRowData(
                partyId: $ligne['party'],
                partyName: ($noms[$ligne['party']] ?? null)?->displayName,
                leaseId: $ligne['lease'],
                leaseReference: $baux[$ligne['lease']]->reference,
                unitId: $lot?->id,
                unitReference: $lot?->reference,
                propertyId: $lot?->propertyId,
                propertyName: $lot?->propertyName,
                mandantPartyId: $couverture?->mandantPartyId,
                mandantName: $couverture === null ? null : ($noms[$couverture->mandantPartyId] ?? null)?->displayName,
                outstanding: $reste,
                buckets: $ligne['buckets'],
                items: $ligne['items'],
                oldestDueDate: $ligne['oldest'],
                lastPaymentOn: $paiements[$ligne['lease']] ?? null,
                caseId: $suivi['case']->id ?? null,
                caseNumber: $suivi['case']->number ?? null,
                caseStatus: $suivi['case']->status ?? null,
                lastActType: $suivi['act']->type ?? null,
                lastActOn: $suivi === null || $suivi['act'] === null ? null : $suivi['act']->performed_on->toDateString(),
            );
        }

        usort($rangees, fn (AgedBalanceRowData $a, AgedBalanceRowData $b): int => $b->outstanding->compare($a->outstanding) ?: strcmp($a->leaseId, $b->leaseId));

        return $rangees;
    }

    /**
     * Dossier non clos de chaque bail (il n'y en a qu'un à la fois) et son dernier acte.
     *
     * @param  list<string>  $idsBaux
     * @return array<string, array{case: RecoveryCase, act: RecoveryAct|null}>
     */
    private function suivis(array $idsBaux): array
    {
        $dossiers = RecoveryCase::query()
            ->whereIn('lease_id', $idsBaux)
            ->whereIn('status', [CaseStatus::Open->value, CaseStatus::InPlan->value])
            ->get();

        $parBail = [];

        foreach ($dossiers as $dossier) {
            $parBail[$dossier->lease_id] ??= $dossier;
        }

        $actes = [];

        foreach (RecoveryAct::query()->whereIn('case_id', array_map(fn (RecoveryCase $d): string => $d->id, array_values($parBail)))->orderByDesc('performed_on')->orderByDesc('id')->get() as $acte) {
            $actes[$acte->case_id] ??= $acte;
        }

        return array_map(fn (RecoveryCase $d): array => ['case' => $d, 'act' => $actes[$d->id] ?? null], $parBail);
    }

    private static function trancheDe(string $echeance, CarbonImmutable $today): string
    {
        $jours = (int) CarbonImmutable::parse($echeance)->diffInDays($today);

        foreach (self::TRANCHES as $cle => $limite) {
            if ($jours <= $limite) {
                return $cle;
            }
        }

        return 'over_90';
    }
}
