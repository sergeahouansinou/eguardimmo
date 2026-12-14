<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Funds;

use App\Modules\Accounting\PublicApi\LedgerAggregates;
use App\Modules\Leases\PublicApi\LeaseDirectory;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\OwnerFunds\Data\MandateFeePeriodData;
use App\Modules\OwnerFunds\PublicApi\OwnerFeeDirectory;
use App\Modules\OwnerFunds\PublicApi\OwnerPayoutDirectory;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Rent\PublicApi\RentLedger;
use App\Modules\Reporting\Data\FundsMandantData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use Carbon\CarbonImmutable;
use Money\Currency;

/**
 * Liste des reversements : une ligne par mandant. Le net reversable n'est pas recalculé ici, il vient de l'évaluation
 * d'OwnerFunds (`/owner-funds/payouts/preview`).
 */
final readonly class PayoutsOverview
{
    private const int UNPAID_REFERENCES = 10;

    private const int UNPAID_PAGE = 500;

    public function __construct(
        private FundsMandants $mandants,
        private LedgerAggregates $grandLivre,
        private OwnerFeeDirectory $honoraires,
        private OwnerPayoutDirectory $reversements,
        private PartyDirectory $parties,
        private UnitDirectory $lots,
        private OrganizationDirectory $organisations,
        private RentLedger $loyers,
        private LeaseDirectory $baux,
    ) {}

    /**
     * @return array<string, mixed>
     */
    public function of(CarbonImmutable $month, CarbonImmutable $today): array
    {
        $devise = $this->organisations->currency();
        $actif = $this->honoraires->isActive();
        $soldes = $actif ? $this->grandLivre->allOwnerFunds($devise, $today) : [];
        $honoraires = [];

        foreach ($this->honoraires->between($month->startOfMonth(), $month->endOfMonth()->startOfDay(), $today) as $mandat) {
            $honoraires[$mandat->mandantPartyId][] = $mandat;
        }

        $mandants = $this->mandants->all($today);
        $comptes = $mandants === [] ? [] : $this->parties->payoutAccounts(array_keys($mandants), $today);
        $vivants = $this->reversements->live();
        $retenues = $this->reversements->holds();
        $lignes = [];

        foreach ($mandants as $id => $mandant) {
            $payable = (int) ($soldes[$id] ?? null)?->payable->getAmount();
            $encaisse = array_sum(array_map(fn (MandateFeePeriodData $m): int => $m->collected, $honoraires[$id] ?? []));
            $vivant = $vivants[$id] ?? null;

            if ($payable === 0 && $encaisse === 0 && $vivant === null) {
                continue;
            }

            $compte = $comptes[$id] ?? null;
            $motif = match (true) {
                ($retenues[$id]['full'] ?? false) => 'active_hold',
                $payable < 0 => 'negative_balance',
                $payable > 0 && $compte === null => 'no_payout_account',
                default => null,
            };

            $lignes[] = [
                'mandant' => AgencyShape::mandant($mandant->party),
                'mandates' => $mandant->mandates,
                'unit_count' => count($mandant->unitIds),
                'collected' => Amount::minor($encaisse, $devise),
                'fees' => $this->fees($honoraires[$id] ?? [], $devise),
                'payable' => Amount::minor($payable, $devise),
                'bank_last4' => $compte?->last4,
                'scheduled_on' => $mandant->scheduledOn,
                'state' => match (true) {
                    $vivant?->status === 'pending' => 'pending',
                    $vivant !== null => 'in_batch',
                    $motif !== null => 'blocked',
                    $payable > 0 => 'to_pay',
                    default => 'nothing_due',
                },
                'blocked_reason' => $motif,
                'batch_id' => $vivant?->batchId,
            ];
        }

        $aVerser = array_values(array_filter($lignes, fn (array $l): bool => $l['state'] === 'to_pay'));
        $dates = array_filter(array_column($aVerser, 'scheduled_on'));
        $dernier = $this->reversements->lastRun();

        return [
            'month' => $month->format('Y-m'),
            'currency' => $devise->getCode(),
            'available' => $actif,
            'rows' => $lignes,
            'totals' => [
                'unit_count' => array_sum(array_column($lignes, 'unit_count')),
                'collected' => Amount::minor(array_sum(array_map(fn (array $l): int => $l['collected']['amount'], $lignes)), $devise),
                'fees' => Amount::minor(array_sum(array_map(fn (array $l): int => $l['fees']['amount'] ?? 0, $lignes)), $devise),
                'payable' => Amount::minor(array_sum(array_map(fn (array $l): int => $l['payable']['amount'], $lignes)), $devise),
            ],
            'kpis' => [
                'to_pay' => [
                    'payable' => Amount::minor(array_sum(array_map(fn (array $l): int => $l['payable']['amount'], $aVerser)), $devise),
                    'mandants' => count($aVerser),
                    'scheduled_on' => $dates === [] ? null : min($dates),
                ],
                'last_run' => $dernier === null ? null : [
                    'batch_id' => $dernier->batchId,
                    'number' => $dernier->number,
                    'executed_on' => $dernier->executedOn,
                    'transfers' => $dernier->count,
                    'total' => Amount::minor($dernier->total, $devise),
                ],
            ],
            'unpaid' => $this->unpaid($mandants, $devise, $today),
            'counts' => [
                'to_pay' => count($aVerser),
                'paid' => $this->reversements->paidCount(),
                'blocked' => count(array_filter($lignes, fn (array $l): bool => $l['state'] === 'blocked')),
            ],
        ];
    }

    /**
     * @param  list<MandateFeePeriodData>  $mandats
     * @return array{amount: int, currency: string}|null
     */
    private function fees(array $mandats, Currency $devise): ?array
    {
        $total = 0;

        foreach ($mandats as $m) {
            if ($m->net === null) {
                return null;
            }

            $total += $m->net + $m->tax;
        }

        return Amount::minor($total, $devise);
    }

    /**
     * Échéances échues et non soldées des lots sous mandat en cours.
     *
     * @param  array<string, FundsMandantData>  $mandants
     * @return array{unit_count: int, installments: int, amount: array{amount: int, currency: string}, units: list<array{id: string, reference: string}>}
     */
    private function unpaid(array $mandants, Currency $devise, CarbonImmutable $today): array
    {
        $parBail = [];
        $apres = null;

        do {
            $page = $this->loyers->unpaidInstallments($today, null, $apres, self::UNPAID_PAGE);

            foreach ($page as $echeance) {
                $apres = $echeance->installmentId;

                if ($echeance->outstanding->isPositive()) {
                    $parBail[$echeance->leaseId][] = (int) $echeance->outstanding->getAmount();
                }
            }
        } while (count($page) === self::UNPAID_PAGE);

        $sousMandat = array_flip(array_merge([], ...array_values(array_map(fn (FundsMandantData $m): array => $m->unitIds, $mandants))));
        $restes = [];
        $echeances = 0;

        foreach ($parBail === [] ? [] : $this->baux->findMany(array_keys($parBail)) as $bail) {
            $lot = $bail->units[0]->unitId ?? null;

            if ($lot !== null && isset($sousMandat[$lot])) {
                $restes[$lot] = ($restes[$lot] ?? 0) + array_sum($parBail[$bail->id]);
                $echeances += count($parBail[$bail->id]);
            }
        }

        arsort($restes);
        $premiers = array_slice(array_keys($restes), 0, self::UNPAID_REFERENCES);
        $fiches = $premiers === [] ? [] : $this->lots->findMany($premiers);

        return [
            'unit_count' => count($restes),
            'installments' => $echeances,
            'amount' => Amount::minor(array_sum($restes), $devise),
            'units' => array_map(fn (string $id): array => ['id' => $id, 'reference' => $fiches[$id]->reference], $premiers),
        ];
    }
}
