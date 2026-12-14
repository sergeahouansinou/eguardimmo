<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Agency;

use App\Modules\Reporting\Data\AgencyUnitData;
use App\Modules\Reporting\Data\MandateFilters;
use App\Modules\Reporting\Data\MandateRowData;
use App\Modules\Reporting\Support\Listing;
use App\Modules\Reporting\Support\MandateState;
use Carbon\CarbonImmutable;

final readonly class MandateList
{
    public const array VIEWS = ['all', 'active', 'renewal', 'ended', 'draft'];

    public const array SORTS = ['reference', 'mandant', 'units', 'end_date'];

    public const array SEARCH_FIELDS = ['all', 'reference', 'mandant', 'address'];

    public function __construct(private MandateRows $lignes) {}

    /**
     * @return array{rows: list<MandateRowData>, meta: array<string, mixed>, counts: array<string, int>, kpis: array<string, mixed>, facets: array<string, mixed>}
     */
    public function of(MandateFilters $filtres, CarbonImmutable $jour): array
    {
        $tous = $this->lignes->all($jour);
        $retenus = array_values(array_filter($tous, fn (MandateRowData $l): bool => $this->matches($l, $filtres)));
        $compteurs = [];

        foreach (self::VIEWS as $vue) {
            $compteurs[$vue] = count(array_filter($retenus, fn (MandateRowData $l): bool => $this->inView($l, $vue)));
        }

        $visibles = array_values(array_filter($retenus, fn (MandateRowData $l): bool => $this->inView($l, $filtres->view)));
        usort($visibles, fn (MandateRowData $a, MandateRowData $b): int => Listing::compare($this->key($a, $filtres->sort), $this->key($b, $filtres->sort), $filtres->descending)
            ?: strnatcmp($a->mandate->reference, $b->mandate->reference)
            ?: strcmp($a->mandate->id, $b->mandate->id));

        return [
            'rows' => array_slice($visibles, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            'meta' => Listing::meta($filtres->page, $filtres->perPage, count($visibles), $jour->toDateString()),
            'counts' => $compteurs,
            'kpis' => $this->kpis($tous),
            'facets' => $this->facets($tous),
        ];
    }

    private function matches(MandateRowData $ligne, MandateFilters $filtres): bool
    {
        return ($filtres->state === null || $ligne->state === $filtres->state)
            && ($filtres->mandantPartyId === null || $ligne->mandant->id === $filtres->mandantPartyId)
            && ($filtres->city === null || in_array(Listing::plain($filtres->city), array_map(fn (AgencyUnitData $l): string => Listing::plain($l->unit->address['city']), $ligne->units), true))
            && ($filtres->feeKind === null || ($ligne->fee['kind'] ?? null) === $filtres->feeKind)
            && ($filtres->endFrom === null || $ligne->endDate >= $filtres->endFrom)
            && ($filtres->endTo === null || $ligne->endDate <= $filtres->endTo)
            && ($filtres->search === null || $this->found($ligne, $filtres->searchIn, $filtres->search));
    }

    private function found(MandateRowData $ligne, string $champ, string $terme): bool
    {
        $adresses = [];

        foreach ($ligne->units as $lot) {
            $adresse = $lot->unit->address;
            array_push($adresses, $lot->unit->reference, $lot->unit->propertyName, $adresse['line1'], $adresse['line2'] ?? null, $adresse['postal_code'].' '.$adresse['city']);
        }

        $textes = [
            'reference' => [$ligne->mandate->reference],
            'mandant' => [$ligne->mandant->displayName, $ligne->mandant->legalFormLabel],
            'address' => $adresses,
        ];

        return Listing::found($champ === 'all' ? array_merge(...array_values($textes)) : $textes[$champ], $terme);
    }

    private function inView(MandateRowData $ligne, string $vue): bool
    {
        return match ($vue) {
            'active' => in_array($ligne->state, MandateState::RUNNING, true),
            'renewal' => $ligne->state === 'to_renew',
            'ended' => $ligne->state === 'ended',
            'draft' => $ligne->state === 'draft',
            default => true,
        };
    }

    private function key(MandateRowData $ligne, string $tri): int|string
    {
        return match ($tri) {
            'mandant' => Listing::plain($ligne->mandant->displayName),
            'units' => count($ligne->units),
            'end_date' => $ligne->endDate,
            default => $ligne->mandate->reference,
        };
    }

    /**
     * KPI des mandats en cours, hors filtres. `fee` n'est renseigné que s'ils ont tous le même barème.
     *
     * @param  list<MandateRowData>  $tous
     * @return array<string, mixed>
     */
    private function kpis(array $tous): array
    {
        $enCours = array_values(array_filter($tous, fn (MandateRowData $l): bool => in_array($l->state, MandateState::RUNNING, true)));
        $lots = [];
        $baremes = [];

        foreach ($enCours as $ligne) {
            foreach ($ligne->units as $lot) {
                $lots[$lot->unit->id] = true;
            }

            $baremes[json_encode($ligne->fee, JSON_THROW_ON_ERROR)] = $ligne->fee;
        }

        $aRenouveler = array_values(array_filter($enCours, fn (MandateRowData $l): bool => $l->state === 'to_renew'));
        usort($aRenouveler, fn (MandateRowData $a, MandateRowData $b): int => [$a->endDate, $a->mandate->reference] <=> [$b->endDate, $b->mandate->reference]);

        return [
            'active' => ['count' => count($enCours), 'unit_count' => count($lots)],
            'fee' => ['uniform' => count($baremes) === 1, 'value' => count($baremes) === 1 ? array_values($baremes)[0] : null],
            'renewals' => [
                'count' => count($aRenouveler),
                'items' => array_map(fn (MandateRowData $l): array => ['id' => $l->mandate->id, 'reference' => $l->mandate->reference, 'end_date' => $l->endDate], array_slice($aRenouveler, 0, 5)),
            ],
        ];
    }

    /**
     * @param  list<MandateRowData>  $tous
     * @return array<string, mixed>
     */
    private function facets(array $tous): array
    {
        $villes = [];
        $mandants = [];

        foreach ($tous as $ligne) {
            $mandants[$ligne->mandant->id] = $ligne->mandant->displayName;

            foreach ($ligne->units as $lot) {
                $villes[Listing::plain($lot->unit->address['city'])] = $lot->unit->address['city'];
            }
        }

        natcasesort($villes);

        return ['cities' => array_values($villes), 'mandants' => Listing::options($mandants)];
    }
}
