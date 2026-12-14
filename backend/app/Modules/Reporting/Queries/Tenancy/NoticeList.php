<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Tenancy;

use App\Modules\Inspections\Data\InspectionSummaryData;
use App\Modules\Inspections\Enums\InspectionKind;
use App\Modules\Inspections\PublicApi\InspectionDirectory;
use App\Modules\Leases\Enums\LeasePhase;
use App\Modules\Leases\Enums\NoticeGivenBy;
use App\Modules\Leases\Enums\NoticeRequestStatus;
use App\Modules\Parties\Data\PartyContactCardData;
use App\Modules\Reporting\Data\AgencyPageData;
use App\Modules\Reporting\Data\LeaseCardData;
use App\Modules\Reporting\Data\NoticeFilters;
use App\Modules\Reporting\Data\NoticeRowData;
use App\Modules\Reporting\Support\LeaseClock;
use App\Modules\Reporting\Support\Listing;
use Carbon\CarbonImmutable;

/**
 * Congés enregistrés sur les baux et demandes des locataires pas encore enregistrées.
 */
final readonly class NoticeList
{
    public const array VIEWS = ['current', 'to_validate', 'done', 'all'];

    public function __construct(
        private LeaseBook $carnet,
        private TenancyFacts $faits,
        private InspectionDirectory $etats,
    ) {}

    /**
     * @return AgencyPageData<NoticeRowData>
     */
    public function of(NoticeFilters $filtres, CarbonImmutable $today): AgencyPageData
    {
        $toutes = $this->rows($today);
        $communes = array_values(array_filter($toutes, fn (NoticeRowData $l): bool => $this->matches($l, $filtres)));
        $comptes = [];

        foreach (self::VIEWS as $vue) {
            $comptes[$vue] = count(array_filter($communes, fn (NoticeRowData $l): bool => $this->inView($l, $vue)));
        }

        $lignes = array_values(array_filter($communes, fn (NoticeRowData $l): bool => $this->inView($l, $filtres->view)));
        usort($lignes, fn (NoticeRowData $a, NoticeRowData $b): int => Listing::compare($this->sortKey($a, $filtres->sort), $this->sortKey($b, $filtres->sort), $filtres->descending)
            ?: Listing::compare($a->id, $b->id, false));

        return new AgencyPageData(
            rows: array_slice($lignes, ($filtres->page - 1) * $filtres->perPage, $filtres->perPage),
            meta: Listing::meta($filtres->page, $filtres->perPage, count($lignes), $today->toDateString()),
            counts: $comptes,
            kpis: $this->kpis($toutes),
            facets: $this->facets($toutes),
        );
    }

    /**
     * @return list<NoticeRowData>
     */
    private function rows(CarbonImmutable $today): array
    {
        $baux = $this->carnet->of($today);
        $sorties = [];

        foreach ($this->etats->all() as $etat) {
            if ($etat->kind === InspectionKind::Exit) {
                $sorties[$etat->leaseId] ??= $etat;
            }
        }

        $lignes = [];

        foreach ($baux as $bail) {
            if ($bail->lease->noticeReceivedOn !== null && ! $bail->isArchived && $bail->phase !== LeasePhase::Draft) {
                $lignes[] = $this->recorded($bail, $sorties[$bail->lease->id] ?? null);
            }
        }

        foreach ($this->faits->noticeRequests() as $demande) {
            $bail = $baux[$demande->leaseId] ?? null;

            if ($bail === null || $bail->isArchived || $bail->lease->noticeReceivedOn !== null || $demande->status === NoticeRequestStatus::Closed) {
                continue;
            }

            $recu = $demande->receivedOn ?? $demande->submittedOn;
            $lignes[] = new NoticeRowData(
                id: $demande->id,
                lease: $bail,
                requestId: $demande->id,
                state: $demande->status === NoticeRequestStatus::Submitted ? 'to_validate' : 'acknowledged',
                receivedOn: $recu,
                departureOn: $demande->requestedDepartureOn,
                givenBy: NoticeGivenBy::Tenant->value,
                reasonKey: $demande->reasonKey,
                noticeMonths: LeaseClock::months($recu, $demande->earliestDepartureOn),
                exitInspection: $sorties[$demande->leaseId] ?? null,
                submittedBy: ($bail->tenants[$demande->partyId] ?? null)?->displayName,
            );
        }

        return $lignes;
    }

    private function recorded(LeaseCardData $bail, ?InspectionSummaryData $sortie): NoticeRowData
    {
        return new NoticeRowData(
            id: $bail->lease->id,
            lease: $bail,
            requestId: null,
            state: $bail->phase === LeasePhase::Ended ? 'done' : 'in_progress',
            receivedOn: $bail->lease->noticeReceivedOn,
            departureOn: $bail->lease->noticeDepartureOn,
            givenBy: $bail->noticeGivenBy,
            reasonKey: $bail->noticeReasonKey,
            noticeMonths: $bail->noticeMonths,
            exitInspection: $sortie,
            submittedBy: null,
        );
    }

    private function inView(NoticeRowData $ligne, string $vue): bool
    {
        return match ($vue) {
            'current' => $ligne->state === 'in_progress' || $ligne->state === 'acknowledged',
            'to_validate' => $ligne->state === 'to_validate',
            'done' => $ligne->state === 'done',
            default => true,
        };
    }

    private function matches(NoticeRowData $ligne, NoticeFilters $f): bool
    {
        $lot = $ligne->lease->unit;
        $textes = [
            'tenant' => array_values(array_map(fn (PartyContactCardData $p): string => $p->displayName, $ligne->lease->tenants)),
            'property' => $lot === null ? [] : [$lot->reference, $lot->propertyName, $lot->address['line1'], $lot->address['city'], $lot->address['postal_code']],
        ];
        $cherches = $f->searchIn === 'all' ? array_merge(...array_values($textes)) : $textes[$f->searchIn];

        return ($f->search === null || Listing::found($cherches, $f->search))
            && ($f->departureFrom === null || ($ligne->departureOn !== null && $ligne->departureOn >= $f->departureFrom))
            && ($f->departureTo === null || ($ligne->departureOn !== null && $ligne->departureOn <= $f->departureTo))
            && ($f->mandantId === null || $ligne->lease->mandant?->id === $f->mandantId)
            && ($f->propertyId === null || $lot?->propertyId === $f->propertyId)
            && ($f->leaseId === null || $ligne->lease->lease->id === $f->leaseId);
    }

    private function sortKey(NoticeRowData $ligne, string $tri): ?string
    {
        $locataires = array_values($ligne->lease->tenants);

        return match ($tri) {
            'received' => $ligne->receivedOn,
            'tenant' => $locataires === [] ? null : Listing::plain($locataires[0]->displayName),
            default => $ligne->departureOn,
        };
    }

    /**
     * Sur toute l'organisation, filtres non appliqués.
     *
     * @param  list<NoticeRowData>  $lignes
     * @return array<string, mixed>
     */
    private function kpis(array $lignes): array
    {
        $enCours = array_values(array_filter($lignes, fn (NoticeRowData $l): bool => $this->inView($l, 'current')));
        $aValider = array_values(array_filter($lignes, fn (NoticeRowData $l): bool => $l->state === 'to_validate'));
        $departs = array_values(array_filter(array_map(fn (NoticeRowData $l): ?string => $l->departureOn, $enCours)));
        $lots = [];

        foreach ($enCours as $ligne) {
            if ($ligne->lease->unit !== null) {
                $lots[$ligne->lease->unit->id] = $ligne->lease->unit->reference;
            }
        }

        $aPublier = array_diff_key($lots, array_flip($this->faits->publishedListingUnits(array_keys($lots))));
        $premier = $aValider === [] ? null : ($aValider[0]->submittedBy ?? null);

        return [
            'current' => ['count' => count($enCours), 'last_departure_on' => $departs === [] ? null : max($departs)],
            'to_validate' => ['count' => count($aValider), 'first_tenant' => $premier],
            'listings_to_publish' => [
                'count' => count($aPublier),
                'units' => array_map(fn (string $id, string $reference): array => ['id' => $id, 'reference' => $reference], array_keys($aPublier), array_values($aPublier)),
            ],
            'inspections_to_plan' => ['count' => count(array_filter($enCours, fn (NoticeRowData $l): bool => $l->exitInspection === null))],
        ];
    }

    /**
     * @param  list<NoticeRowData>  $lignes
     * @return array<string, mixed>
     */
    private function facets(array $lignes): array
    {
        $mandants = [];
        $immeubles = [];

        foreach ($lignes as $ligne) {
            if ($ligne->lease->mandant !== null) {
                $mandants[$ligne->lease->mandant->id] = $ligne->lease->mandant->displayName;
            }

            if ($ligne->lease->unit !== null) {
                $immeubles[$ligne->lease->unit->propertyId] = $ligne->lease->unit->propertyName;
            }
        }

        return ['mandants' => Listing::options($mandants), 'properties' => Listing::options($immeubles)];
    }
}
