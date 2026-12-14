<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Data\MandantFilters;
use App\Modules\Reporting\Data\MandantRowData;
use App\Modules\Reporting\Support\AgencyShape;
use App\Modules\Reporting\Support\Amount;
use App\Modules\Reporting\Support\Listing;
use App\Modules\Reporting\Support\MandateState;
use Carbon\CarbonImmutable;

final readonly class MandantList
{
    public const array VIEWS = ['all', 'active', 'renewal', 'no_iban', 'archived'];

    public const array SORTS = ['name', 'units', 'monthly_rent', 'payable', 'end_date'];

    public const array SEARCH_FIELDS = ['all', 'name', 'email', 'iban'];

    public function __construct(private MandantRows $lignes, private OrganizationDirectory $organisations) {}

    /**
     * @return array{rows: list<MandantRowData>, meta: array<string, mixed>, counts: array<string, int>, kpis: array<string, mixed>, facets: array<string, mixed>}
     */
    public function of(MandantFilters $filtres, CarbonImmutable $jour): array
    {
        $tous = $this->lignes->all($jour);
        $retenus = array_values(array_filter($tous, fn (MandantRowData $l): bool => $this->matches($l, $filtres)));
        $compteurs = [];

        foreach (self::VIEWS as $vue) {
            $compteurs[$vue] = count(array_filter($retenus, fn (MandantRowData $l): bool => $this->inView($l, $vue)));
        }

        $visibles = array_values(array_filter($retenus, fn (MandantRowData $l): bool => $this->inView($l, $filtres->view)));
        usort($visibles, fn (MandantRowData $a, MandantRowData $b): int => Listing::compare($this->key($a, $filtres->sort), $this->key($b, $filtres->sort), $filtres->descending)
            ?: strnatcmp(Listing::plain($a->party->displayName), Listing::plain($b->party->displayName))
            ?: strcmp($a->party->id, $b->party->id));

        return [
            'rows' => array_slice($visibles, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            'meta' => Listing::meta($filtres->page, $filtres->perPage, count($visibles), $jour->toDateString()),
            'counts' => $compteurs,
            'kpis' => $this->kpis($tous, $jour),
            'facets' => $this->facets($tous),
        ];
    }

    private function matches(MandantRowData $ligne, MandantFilters $filtres): bool
    {
        return ($filtres->type === null || AgencyShape::type($ligne->party) === $filtres->type)
            && ($filtres->mandateState === null || in_array($filtres->mandateState, $ligne->mandateStates, true))
            && ($filtres->endFrom === null || $ligne->endDate >= $filtres->endFrom)
            && ($filtres->endTo === null || $ligne->endDate <= $filtres->endTo)
            && ($filtres->city === null || in_array(Listing::plain($filtres->city), array_map(fn (AgencyUnitData $l): string => Listing::plain($l->unit->address['city']), $ligne->units), true))
            && ($filtres->withDebt === null || ($ligne->debt !== null) === $filtres->withDebt)
            && ($filtres->search === null || $this->found($ligne, $filtres->searchIn, $filtres->search));
    }

    /**
     * L'IBAN est chiffré : la recherche ne porte que sur ses quatre derniers caractères.
     */
    private function found(MandantRowData $ligne, string $champ, string $terme): bool
    {
        $textes = [
            'name' => [$ligne->party->displayName, $ligne->party->legalFormLabel],
            'email' => [$ligne->party->email],
            'iban' => [$ligne->ibanLast4],
        ];

        return Listing::found($champ === 'all' ? array_merge(...array_values($textes)) : $textes[$champ], $terme);
    }

    private function inView(MandantRowData $ligne, string $vue): bool
    {
        return match ($vue) {
            'active' => $ligne->state === 'active',
            'renewal' => $ligne->state === 'to_renew',
            'no_iban' => $ligne->state !== 'archived' && $ligne->ibanLast4 === null,
            'archived' => $ligne->state === 'archived',
            default => $ligne->state !== 'archived',
        };
    }

    private function key(MandantRowData $ligne, string $tri): int|string|null
    {
        return match ($tri) {
            'units' => count($ligne->units),
            'monthly_rent' => (int) $ligne->monthlyRent->getAmount(),
            'payable' => $ligne->payable === null ? null : (int) $ligne->payable->getAmount(),
            'end_date' => $ligne->endDate,
            default => Listing::plain($ligne->party->displayName),
        };
    }

    /**
     * KPI de tous les mandants non archivés, hors filtres.
     *
     * @param  list<MandantRowData>  $tous
     * @return array<string, mixed>
     */
    private function kpis(array $tous, CarbonImmutable $jour): array
    {
        $devise = $this->organisations->currency();
        $suivis = array_values(array_filter($tous, fn (MandantRowData $l): bool => $l->state !== 'archived'));
        $parType = array_fill_keys(AgencyShape::TYPES, 0);
        $lots = [];
        $fondsActifs = false;
        $dates = [];
        $datesAttente = [];
        $aRenouveler = [];

        foreach ($suivis as $ligne) {
            $parType[AgencyShape::type($ligne->party)]++;

            foreach ($ligne->units as $lot) {
                $lots[$lot->unit->id] = $lot->rent;
            }

            $fondsActifs = $fondsActifs || $ligne->payable !== null;

            if ($ligne->payoutDay !== null) {
                $date = MandateState::nextPayout($ligne->payoutDay, $jour);
                $dates[] = $date;
                $ligne->payable?->isPositive() === true && $datesAttente[] = $date;
            }

            $ligne->state === 'to_renew' && $aRenouveler[] = $ligne->endDate;
        }

        $aReverser = array_map(fn (MandantRowData $l) => $l->payable?->isPositive() === true ? $l->payable : null, $suivis);
        $retenues = $datesAttente === [] ? $dates : $datesAttente;

        return [
            'mandants' => ['total' => count($suivis), 'by_type' => $parType],
            'monthly_rent' => ['amount' => Amount::of(Amount::sum(array_values($lots), $devise)), 'unit_count' => count($lots)],
            'payable' => [
                'amount' => $fondsActifs ? Amount::of(Amount::sum($aReverser, $devise)) : null,
                'next_payout_on' => $retenues === [] ? null : min($retenues),
            ],
            'renewals' => ['count' => count($aRenouveler), 'before' => $aRenouveler === [] ? null : max($aRenouveler)],
        ];
    }

    /**
     * @param  list<MandantRowData>  $tous
     * @return array<string, mixed>
     */
    private function facets(array $tous): array
    {
        $villes = [];

        foreach ($tous as $ligne) {
            foreach ($ligne->units as $lot) {
                $villes[Listing::plain($lot->unit->address['city'])] = $lot->unit->address['city'];
            }
        }

        natcasesort($villes);

        return [
            'cities' => array_values($villes),
            'types' => array_values(array_intersect(AgencyShape::TYPES, array_map(fn (MandantRowData $l): string => AgencyShape::type($l->party), $tous))),
        ];
    }
}
