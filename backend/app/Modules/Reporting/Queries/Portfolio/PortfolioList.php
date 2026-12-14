<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Portfolio;

use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use App\Modules\Reporting\Data\PortfolioFilters;
use App\Modules\Reporting\Data\PortfolioPageData;
use App\Modules\Reporting\Data\PortfolioRowData;
use App\Modules\Reporting\Enums\PortfolioSearchField;
use App\Modules\Reporting\Enums\PortfolioSort;
use App\Modules\Reporting\Enums\PortfolioView;
use App\Modules\Reporting\Queries\Cards\RentKpis;
use App\Modules\Reporting\Support\Months;
use Carbon\CarbonImmutable;
use Illuminate\Support\Str;
use Money\Money;

/**
 * Filtres, tri, compteurs et pagination sur le parc composé : ces faits viennent de plusieurs modules, ils se filtrent ici.
 */
final readonly class PortfolioList
{
    public function __construct(
        private UnitDirectory $lots,
        private PortfolioRows $lignes,
        private RentKpis $loyers,
        private OrganizationDirectory $organisations,
    ) {}

    public function of(PortfolioFilters $filtres, CarbonImmutable $jour): PortfolioPageData
    {
        $parc = $this->lignes->of($this->lots->portfolio(), $jour);
        $retenues = array_values(array_filter($parc, fn (PortfolioRowData $l): bool => $this->matches($l, $filtres)));
        $compteurs = [];

        foreach (PortfolioView::cases() as $vue) {
            $compteurs[$vue->value] = count(array_filter($retenues, fn (PortfolioRowData $l): bool => $this->inView($l, $vue)));
        }

        $visibles = $this->sorted(array_values(array_filter($retenues, fn (PortfolioRowData $l): bool => $this->inView($l, $filtres->view))), $filtres);
        $total = count($visibles);

        return new PortfolioPageData(
            rows: array_slice($visibles, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            meta: [
                'page' => $filtres->page,
                'per_page' => $filtres->perPage,
                'total' => $total,
                'last_page' => max(1, intdiv($total + $filtres->perPage - 1, $filtres->perPage)),
                'as_of' => $jour->toDateString(),
            ],
            counts: $compteurs,
            kpis: $this->kpis($parc, $jour),
            facets: $this->facets($parc),
        );
    }

    private function matches(PortfolioRowData $ligne, PortfolioFilters $filtres): bool
    {
        $lot = $ligne->unit->unit;

        return ($filtres->letting === null || $ligne->letting() === $filtres->letting)
            && ($filtres->unitTypeTermId === null || $lot->unitTypeTermId === $filtres->unitTypeTermId)
            && ($filtres->propertyId === null || $lot->propertyId === $filtres->propertyId)
            && ($filtres->city === null || mb_strtolower($lot->address['city']) === mb_strtolower($filtres->city))
            && ($filtres->mandantPartyId === null || $ligne->mandate?->coverage->mandantPartyId === $filtres->mandantPartyId)
            && ($filtres->tenantPartyId === null || isset($ligne->tenants[$filtres->tenantPartyId]))
            && ($filtres->withDebt === null || ($ligne->debt !== null) === $filtres->withDebt)
            && ($filtres->search === null || $this->found($ligne, $filtres->searchIn, $filtres->search));
    }

    private function found(PortfolioRowData $ligne, PortfolioSearchField $champ, string $terme): bool
    {
        $lot = $ligne->unit->unit;
        $textes = [
            PortfolioSearchField::Unit->value => [$lot->reference, $lot->propertyName],
            PortfolioSearchField::Address->value => [$lot->address['line1'], $lot->address['line2'] ?? '', $lot->address['postal_code'].' '.$lot->address['city']],
            PortfolioSearchField::Tenant->value => array_values($ligne->tenants),
            PortfolioSearchField::Reference->value => [$lot->reference, $ligne->lease->reference ?? '', $ligne->mandate->coverage->reference ?? ''],
        ];
        $cherches = $champ === PortfolioSearchField::All ? array_merge(...array_values($textes)) : $textes[$champ->value];
        $aiguille = $this->plain($terme);

        foreach ($cherches as $texte) {
            if (str_contains($this->plain($texte), $aiguille)) {
                return true;
            }
        }

        return false;
    }

    private function plain(string $texte): string
    {
        return mb_strtolower(Str::ascii($texte));
    }

    private function inView(PortfolioRowData $ligne, PortfolioView $vue): bool
    {
        return match ($vue) {
            PortfolioView::All => true,
            PortfolioView::Debt => $ligne->debt !== null,
            PortfolioView::Notice => $ligne->occupancy() === 'notice',
            PortfolioView::Vacant => $ligne->occupancy() === 'vacant',
            PortfolioView::MandateRenewal => $ligne->mandate?->toRenew === true,
        };
    }

    /**
     * Les valeurs absentes restent en fin de liste dans les deux sens ; l'égalité se départage par adresse puis référence.
     *
     * @param  list<PortfolioRowData>  $lignes
     * @return list<PortfolioRowData>
     */
    private function sorted(array $lignes, PortfolioFilters $filtres): array
    {
        $sens = $filtres->descending ? -1 : 1;

        usort($lignes, function (PortfolioRowData $a, PortfolioRowData $b) use ($filtres, $sens): int {
            $x = $this->key($a, $filtres->sort);
            $y = $this->key($b, $filtres->sort);

            if (($x === null) !== ($y === null)) {
                return $x === null ? 1 : -1;
            }

            $ordre = is_string($x) && is_string($y) ? strnatcmp($x, $y) : $x <=> $y;

            return $ordre * $sens
                ?: strnatcmp((string) $this->key($a, PortfolioSort::Address), (string) $this->key($b, PortfolioSort::Address))
                ?: strnatcmp($a->unit->unit->reference, $b->unit->unit->reference)
                ?: strcmp($a->unit->unit->id, $b->unit->unit->id);
        });

        return $lignes;
    }

    private function key(PortfolioRowData $ligne, PortfolioSort $tri): int|string|null
    {
        $lot = $ligne->unit->unit;
        $locataire = array_values($ligne->tenants)[0] ?? null;

        return match ($tri) {
            PortfolioSort::Address => $this->plain($lot->address['city'].' '.$lot->address['line1']),
            PortfolioSort::Reference => $this->plain($lot->reference),
            PortfolioSort::Letting => $ligne->letting()?->value,
            PortfolioSort::Mandant => $ligne->mandate === null ? null : $this->plain($ligne->mandate->mandantName),
            PortfolioSort::Tenant => $locataire === null ? null : $this->plain($locataire),
            PortfolioSort::Rent => $ligne->rent === null ? null : (int) $ligne->rent->total()->getAmount(),
            PortfolioSort::Debt => $ligne->debt === null ? null : (int) $ligne->debt->amount->getAmount(),
            PortfolioSort::State => match ($ligne->state()) {
                'debt' => 0,
                'notice' => 1,
                'vacant' => 2,
                default => 3,
            },
        };
    }

    /**
     * KPI du parc entier, hors filtres. Les montants du mois et la dette sont en devise de l'organisation.
     *
     * @param  list<PortfolioRowData>  $parc
     * @return array<string, mixed>
     */
    private function kpis(array $parc, CarbonImmutable $jour): array
    {
        [$mois, $debut, $fin] = Months::bounds(null, $jour);
        $devise = $this->organisations->currency();
        $dette = new Money(0, $devise);
        $enDette = 0;
        $mandants = [];

        foreach ($parc as $ligne) {
            if ($ligne->debt !== null) {
                $dette = $ligne->debt->amount->getCurrency()->equals($devise) ? $dette->add($ligne->debt->amount) : $dette;
                $enDette++;
            }

            if ($ligne->mandate !== null) {
                $mandants[$ligne->mandate->coverage->mandantPartyId] = true;
            }
        }

        $vacants = count(array_filter($parc, fn (PortfolioRowData $l): bool => $l->lease === null));

        return [
            'units' => [
                'total' => count($parc),
                'rented' => count($parc) - $vacants,
                'vacant' => $vacants,
                'under_mandate' => count(array_filter($parc, fn (PortfolioRowData $l): bool => $l->mandate !== null)),
                'mandants' => count($mandants),
            ],
            'month' => ['month' => $mois, ...$this->loyers->of($debut, $fin)],
            'debt' => ['amount' => ['amount' => (int) $dette->getAmount(), 'currency' => $devise->getCode()], 'units' => $enDette],
        ];
    }

    /**
     * @param  list<PortfolioRowData>  $parc
     * @return array<string, list<mixed>>
     */
    private function facets(array $parc): array
    {
        $villes = [];
        $types = [];
        $sites = [];
        $mandants = [];
        $locataires = [];

        foreach ($parc as $ligne) {
            $lot = $ligne->unit->unit;
            $villes[mb_strtolower($lot->address['city'])] = $lot->address['city'];
            $types[$lot->unitTypeTermId] = $ligne->unit->unitTypeLabel;
            $sites[$lot->propertyId] = $lot->propertyName;
            $locataires += $ligne->tenants;

            if ($ligne->mandate !== null) {
                $mandants[$ligne->mandate->coverage->mandantPartyId] = $ligne->mandate->mandantName;
            }
        }

        natcasesort($villes);

        return [
            'cities' => array_values($villes),
            'unit_types' => $this->options($types),
            'properties' => $this->options($sites),
            'mandants' => $this->options($mandants),
            'tenants' => $this->options($locataires),
        ];
    }

    /**
     * @param  array<string, string>  $libelles  par identifiant
     * @return list<array{id: string, label: string}>
     */
    private function options(array $libelles): array
    {
        natcasesort($libelles);

        return array_map(fn (string $id, string $libelle): array => ['id' => $id, 'label' => $libelle], array_keys($libelles), array_values($libelles));
    }
}
