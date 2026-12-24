<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Identity\Models\User;
use App\Modules\Inspections\Data\InspectionSummaryData;
use App\Modules\Inspections\PublicApi\InspectionDirectory;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Reporting\Data\AgencyPageData;
use App\Modules\Reporting\Data\InspectionFilters;
use App\Modules\Reporting\Data\InspectionRowData;
use App\Modules\Reporting\Support\Listing;
use Carbon\CarbonImmutable;

final readonly class InspectionList
{
    public const array VIEWS = ['all', 'signed', 'unsigned'];

    public function __construct(
        private LeaseBook $carnet,
        private InspectionDirectory $etats,
    ) {}

    /**
     * @return AgencyPageData<InspectionRowData>
     */
    public function of(InspectionFilters $filtres, CarbonImmutable $today): AgencyPageData
    {
        $toutes = $this->rows($today);
        $communes = array_values(array_filter($toutes, fn (InspectionRowData $l): bool => $this->matches($l, $filtres)));
        $comptes = [];

        foreach (self::VIEWS as $vue) {
            $comptes[$vue] = count(array_filter($communes, fn (InspectionRowData $l): bool => $this->inView($l, $vue)));
        }

        $lignes = array_values(array_filter($communes, fn (InspectionRowData $l): bool => $this->inView($l, $filtres->view)));
        usort($lignes, fn (InspectionRowData $a, InspectionRowData $b): int => Listing::compare($this->sortKey($a, $filtres->sort), $this->sortKey($b, $filtres->sort), $filtres->descending)
            ?: Listing::compare($a->inspection->id, $b->inspection->id, false));
        $immeubles = [];

        foreach ($toutes as $ligne) {
            if ($ligne->lease->unit !== null) {
                $immeubles[$ligne->lease->unit->propertyId] = $ligne->lease->unit->propertyName;
            }
        }

        return new AgencyPageData(
            rows: array_slice($lignes, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            meta: Listing::meta($filtres->page, $filtres->perPage, count($lignes), $today->toDateString()),
            counts: $comptes,
            kpis: [],
            facets: ['properties' => Listing::options($immeubles)],
        );
    }

    /**
     * @return list<InspectionRowData>
     */
    private function rows(CarbonImmutable $today): array
    {
        $etats = $this->etats->all();

        if ($etats === []) {
            return [];
        }

        $baux = $this->carnet->of($today, array_values(array_unique(array_map(fn (InspectionSummaryData $e): string => $e->leaseId, $etats))));
        $noms = User::withTrashed()->whereIn('id', array_values(array_unique(array_map(fn (InspectionSummaryData $e): string => $e->recordedByUserId, $etats))))->pluck('name', 'id')->all();
        $lignes = [];

        foreach ($etats as $etat) {
            if (isset($baux[$etat->leaseId])) {
                $nom = $noms[$etat->recordedByUserId] ?? null;
                $lignes[] = new InspectionRowData($etat, $baux[$etat->leaseId], is_string($nom) ? $nom : null);
            }
        }

        return $lignes;
    }

    private function inView(InspectionRowData $ligne, string $vue): bool
    {
        return match ($vue) {
            'signed' => $ligne->inspection->signatories > 0,
            'unsigned' => $ligne->inspection->signatories === 0,
            default => true,
        };
    }

    private function matches(InspectionRowData $ligne, InspectionFilters $f): bool
    {
        $lot = $ligne->lease->unit;
        $textes = [
            'tenant' => array_values(array_map(fn (PartyContactCardData $p): string => $p->displayName, $ligne->lease->tenants)),
            'property' => $lot === null ? [] : [$lot->reference, $lot->propertyName, $lot->address['line1'], $lot->address['city'], $lot->address['postal_code']],
        ];
        $cherches = $f->searchIn === 'all' ? array_merge(...array_values($textes)) : $textes[$f->searchIn];
        $etat = $ligne->inspection;

        return ($f->search === null || Listing::found($cherches, $f->search))
            && ($f->kind === null || $etat->kind->value === $f->kind)
            && ($f->dateFrom === null || $etat->performedOn >= $f->dateFrom)
            && ($f->dateTo === null || $etat->performedOn <= $f->dateTo)
            && ($f->performedBy === null || $etat->performedBy->value === $f->performedBy)
            && ($f->propertyId === null || $lot?->propertyId === $f->propertyId)
            && ($f->leaseId === null || $etat->leaseId === $f->leaseId)
            && ($f->published === null || ($etat->publishedOn !== null) === $f->published)
            && ($f->status === null || $etat->status->value === $f->status);
    }

    private function sortKey(InspectionRowData $ligne, string $tri): ?string
    {
        $lot = $ligne->lease->unit;

        return $tri === 'unit'
            ? ($lot === null ? null : Listing::plain($lot->propertyName.' '.$lot->reference))
            : $ligne->inspection->performedOn;
    }
}
