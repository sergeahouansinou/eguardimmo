<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Reporting\Data\AgencyPageData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\TenantFilters;
use App\Modules\Reporting\Data\TenantRowData;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\Listing;
use Carbon\CarbonImmutable;

final readonly class TenantList
{
    public const array VIEWS = ['all', 'debt', 'notice', 'without_insurance', 'former', 'without_lease', 'to_follow'];

    public const array SITUATIONS = ['up_to_date', 'unpaid', 'notice', 'upcoming', 'former', 'without_lease'];

    public const array DEBT_LEVELS = ['in_debt', 'over_one_rent', 'over_three_rents'];

    public const array AGES = ['0_30', '31_60', '61_90', 'over_90'];

    public const array FOLLOW_UPS = ['payment_plan', 'procedure'];

    private const int MOIS_PONCTUALITE = 3;

    public function __construct(
        private LeaseBook $carnet,
        private TenantRows $lignes,
        private TenancyFacts $faits,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * @return AgencyPageData<TenantRowData>
     */
    public function of(TenantFilters $filtres, CarbonImmutable $today): AgencyPageData
    {
        $depuis = $today->subMonthsNoOverflow(self::MOIS_PONCTUALITE);
        $baux = $this->carnet->of($today, punctualSince: $depuis);
        $toutes = $this->lignes->of($baux, $today, $this->faits->partiesWithoutLease());

        $communes = array_values(array_filter($toutes, fn (TenantRowData $l): bool => $this->matches($l, $filtres)));
        $dansLaVue = array_values(array_filter($communes, fn (TenantRowData $l): bool => $this->inView($l, $filtres->view)));
        $retenues = array_values(array_filter($communes, fn (TenantRowData $l): bool => $this->matchesDebt($l, $filtres)));
        $comptes = [];

        foreach (self::VIEWS as $vue) {
            $comptes[$vue] = count(array_filter($retenues, fn (TenantRowData $l): bool => $this->inView($l, $vue)));
        }

        $lignes = array_values(array_filter($retenues, fn (TenantRowData $l): bool => $this->inView($l, $filtres->view)));
        usort($lignes, fn (TenantRowData $a, TenantRowData $b): int => Listing::compare($this->sortKey($a, $filtres->sort), $this->sortKey($b, $filtres->sort), $filtres->descending)
            ?: Listing::compare($a->party->displayName, $b->party->displayName, false));

        return new AgencyPageData(
            rows: array_slice($lignes, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            meta: Listing::meta($filtres->page, $filtres->perPage, count($lignes), $today->toDateString()),
            counts: $comptes,
            kpis: $this->kpis($toutes, $depuis),
            facets: $this->facets($toutes, $dansLaVue),
        );
    }

    private function inView(TenantRowData $ligne, string $vue): bool
    {
        $present = $ligne->state !== 'former' && $ligne->state !== 'without_lease';

        return match ($vue) {
            'debt' => $present && $ligne->debt !== null,
            'notice' => $present && $ligne->lease?->phase === LeasePhase::Notice,
            'without_insurance' => $present && $this->uninsured($ligne->lease),
            'former' => $ligne->state === 'former',
            'without_lease' => $ligne->state === 'without_lease',
            'to_follow' => $present && ($ligne->debt !== null || $ligne->lease?->phase === LeasePhase::Notice),
            default => $present,
        };
    }

    private function uninsured(?LeaseCardData $bail): bool
    {
        return $bail !== null && ($bail->insurance === 'missing' || $bail->insurance === 'expired');
    }

    private function matches(TenantRowData $ligne, TenantFilters $f): bool
    {
        $bail = $ligne->lease;
        $lot = $bail?->unit;
        $textes = [
            'name' => [$ligne->party->displayName],
            'email' => [$ligne->party->email],
            'phone' => [$ligne->party->phone],
            'property' => $lot === null ? [] : [$lot->reference, $lot->propertyName, $lot->address['line1'], $lot->address['city'], $lot->address['postal_code']],
        ];
        $cherches = $f->searchIn === 'all' ? array_merge(...array_values($textes)) : $textes[$f->searchIn];

        return ($f->search === null || Listing::found($cherches, $f->search))
            && ($f->kind === null || $ligne->party->kind->value === $f->kind)
            && ($f->letting === null || $bail?->letting?->value === $f->letting)
            && ($f->mandantId === null || $bail?->mandant?->id === $f->mandantId)
            && ($f->propertyId === null || $lot?->propertyId === $f->propertyId)
            && ($f->situation === null || $ligne->state === $f->situation)
            && ($f->sinceFrom === null || ($ligne->since !== null && $ligne->since >= $f->sinceFrom))
            && ($f->sinceTo === null || ($ligne->since !== null && $ligne->since <= $f->sinceTo));
    }

    private function matchesDebt(TenantRowData $ligne, TenantFilters $f): bool
    {
        $montant = $ligne->debt === null ? 0 : (int) $ligne->debt->amount->getAmount();

        return ($f->debtLevel === null || $this->level($ligne, $f->debtLevel))
            && ($f->amountMin === null || $montant >= $f->amountMin)
            && ($f->amountMax === null || $montant <= $f->amountMax)
            && ($f->age === null || $this->age($ligne) === $f->age)
            && ($f->followUp === null || in_array($f->followUp, $ligne->followUps, true));
    }

    private function level(TenantRowData $ligne, string $niveau): bool
    {
        if ($ligne->debt === null) {
            return false;
        }

        $loyer = $ligne->lease?->rent?->total();
        $fois = match ($niveau) {
            'over_one_rent' => 1,
            'over_three_rents' => 3,
            default => 0,
        };

        return $fois === 0 || ($loyer !== null && $loyer->isSameCurrency($ligne->debt->amount) && $ligne->debt->amount->greaterThan($loyer->multiply($fois)));
    }

    private function age(TenantRowData $ligne): ?string
    {
        return match (true) {
            $ligne->debt === null => null,
            $ligne->debt->daysLate <= 30 => '0_30',
            $ligne->debt->daysLate <= 60 => '31_60',
            $ligne->debt->daysLate <= 90 => '61_90',
            default => 'over_90',
        };
    }

    private function sortKey(TenantRowData $ligne, string $tri): int|string|null
    {
        return match ($tri) {
            'since' => $ligne->since,
            'unit' => $ligne->lease?->unit === null ? null : Listing::plain($ligne->lease->unit->propertyName.' '.$ligne->lease->unit->reference),
            'mandant' => $ligne->lease?->mandant === null ? null : Listing::plain($ligne->lease->mandant->displayName),
            'rent' => $ligne->lease?->rent === null ? null : (int) $ligne->lease->rent->total()->getAmount(),
            'debt' => $ligne->debt === null ? null : (int) $ligne->debt->amount->getAmount(),
            'paid_on' => $ligne->lease?->standing?->lastPaidOn,
            default => Listing::plain($ligne->party->displayName),
        };
    }

    /**
     * Sur toute l'organisation, filtres non appliqués.
     *
     * @param  list<TenantRowData>  $lignes
     * @return array<string, mixed>
     */
    private function kpis(array $lignes, CarbonImmutable $depuis): array
    {
        $presents = array_filter($lignes, fn (TenantRowData $l): bool => $this->inView($l, 'all'));
        $baux = [];
        $impayes = [];
        $endettes = 0;
        $retard = 0;

        foreach ($presents as $ligne) {
            if ($ligne->lease !== null) {
                $baux[$ligne->lease->lease->id] = $ligne->lease;
            }

            if ($ligne->debt !== null) {
                $endettes++;
                $retard = max($retard, $ligne->debt->daysLate);

                foreach ($ligne->leaseIds as $id) {
                    $impayes[$id] = true;
                }
            }
        }

        $devise = $this->organisations->currency();
        $aLHeure = 0;
        $echues = 0;
        $montants = [];

        foreach ($baux as $id => $bail) {
            $aLHeure += $bail->standing === null ? 0 : $bail->standing->paidOnTime;
            $echues += $bail->standing === null ? 0 : $bail->standing->fallenDue;

            if (isset($impayes[$id])) {
                $montants[] = $bail->debt?->amount;
            }
        }

        $enCours = array_filter($baux, fn (LeaseCardData $b): bool => $b->phase === LeasePhase::Running || $b->phase === LeasePhase::Notice);

        return [
            'tenants' => [
                'total' => count($presents),
                'leases' => count($enCours),
                'notice' => count(array_filter($enCours, fn (LeaseCardData $b): bool => $b->phase === LeasePhase::Notice)),
            ],
            'debt' => ['amount' => Amount::of(Amount::sum($montants, $devise)), 'tenants' => $endettes, 'oldest_days' => $endettes === 0 ? null : $retard],
            'punctuality' => ['since' => $depuis->toDateString(), 'on_time' => $aLHeure, 'total' => $echues, 'percent' => $echues === 0 ? null : intdiv($aLHeure * 100, $echues)],
            'without_insurance' => count(array_filter($presents, fn (TenantRowData $l): bool => $this->uninsured($l->lease))),
        ];
    }

    /**
     * @param  list<TenantRowData>  $toutes
     * @param  list<TenantRowData>  $vue  lignes de la vue avant les filtres de dette
     * @return array<string, mixed>
     */
    private function facets(array $toutes, array $vue): array
    {
        $mandants = [];
        $immeubles = [];

        foreach ($toutes as $ligne) {
            if ($ligne->lease?->mandant !== null) {
                $mandants[$ligne->lease->mandant->id] = $ligne->lease->mandant->displayName;
            }

            if ($ligne->lease?->unit !== null) {
                $immeubles[$ligne->lease->unit->propertyId] = $ligne->lease->unit->propertyName;
            }
        }

        $compte = fn (callable $garde): int => count(array_filter($vue, $garde));

        return [
            'mandants' => Listing::options($mandants),
            'properties' => Listing::options($immeubles),
            'debt' => [
                'situation' => array_combine(self::DEBT_LEVELS, array_map(fn (string $n): int => $compte(fn (TenantRowData $l): bool => $this->level($l, $n)), self::DEBT_LEVELS)),
                'age' => array_combine(self::AGES, array_map(fn (string $a): int => $compte(fn (TenantRowData $l): bool => $this->age($l) === $a), self::AGES)),
                'follow_up' => array_combine(self::FOLLOW_UPS, array_map(fn (string $s): int => $compte(fn (TenantRowData $l): bool => in_array($s, $l->followUps, true)), self::FOLLOW_UPS)),
            ],
        ];
    }
}
