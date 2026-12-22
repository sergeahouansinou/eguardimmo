<?php

declare(strict_types=1);

namespace App\Modules\Maintenance\Queries;

use App\Modules\Maintenance\Data\InterventionFilters;
use App\Modules\Maintenance\Data\Lookups;
use App\Modules\Maintenance\Enums\ErrorCode;
use App\Modules\Maintenance\Enums\InterventionTab;
use App\Modules\Maintenance\Enums\Priority;
use App\Modules\Maintenance\Enums\QuoteStatus;
use App\Modules\Maintenance\Models\Intervention;
use App\Modules\Maintenance\Support\InterventionSearch;
use App\Modules\Parties\PublicApi\PartyDirectory;
use App\Modules\Properties\PublicApi\UnitDirectory;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Pagination\Cursor;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Str;

final readonly class Interventions
{
    public function __construct(
        private PartyDirectory $parties,
        private UnitDirectory $lots,
        private InterventionSearch $recherche,
    ) {}

    /**
     * Par curseur, tri par identifiant UUID v7 décroissant ; par numéro de page, tri demandé. Sous le contexte de l'organisation.
     *
     * @return CursorPaginator<int, Intervention>|LengthAwarePaginator<int, Intervention>
     */
    public function page(InterventionFilters $filtres, CarbonImmutable $today): CursorPaginator|LengthAwarePaginator
    {
        $requete = $this->filtered($filtres)
            ->with(['visits', 'quotes' => fn (HasMany $q) => $q->where('status', QuoteStatus::Received)])
            ->when($filtres->tab !== null, fn (Builder $q) => $q->whereIn('status', $filtres->tab?->statuses() ?? []))
            ->when($filtres->status !== null, fn (Builder $q) => $q->where('status', $filtres->status))
            ->when($filtres->overdue, fn (Builder $q) => $q->whereIn('status', InterventionTab::Open->statuses())->where('due_on', '<', $today->toDateString()));

        if ($filtres->page === null) {
            return $requete->orderByDesc('id')->cursorPaginate($filtres->perPage, cursor: $filtres->cursor === null ? null : Cursor::fromEncoded($filtres->cursor));
        }

        if ($filtres->sort === 'priority') {
            $requete->orderByRaw('CASE priority WHEN ? THEN 0 WHEN ? THEN 1 ELSE 2 END', [Priority::Urgent->value, Priority::Normal->value]);
        }

        if ($filtres->sort !== 'recent') {
            $requete->orderByRaw('CASE WHEN due_on IS NULL THEN 1 ELSE 0 END')->orderBy('due_on');
        }

        return $requete->orderByDesc('id')->paginate($filtres->perPage, ['*'], 'page', $filtres->page);
    }

    /**
     * Compteurs d'onglet : ils suivent les filtres et la recherche, ni l'onglet ni le statut.
     *
     * @return array{open: int, done: int, archived: int}
     */
    public function tabs(InterventionFilters $filtres): array
    {
        $parStatut = $this->filtered($filtres)->toBase()->selectRaw('status, COUNT(*) AS total')->groupBy('status')->pluck('total', 'status');
        $compter = fn (InterventionTab $onglet): int => (int) $parStatut->only($onglet->statuses())->sum();

        return ['open' => $compter(InterventionTab::Open), 'done' => $compter(InterventionTab::Done), 'archived' => $compter(InterventionTab::Archived)];
    }

    /**
     * @return Builder<Intervention>
     */
    private function filtered(InterventionFilters $filtres): Builder
    {
        return Intervention::query()
            ->when($filtres->priority !== null, fn (Builder $q) => $q->where('priority', $filtres->priority))
            ->when($filtres->unitId !== null, fn (Builder $q) => $q->where('unit_id', $filtres->unitId))
            ->when($filtres->propertyId !== null, fn (Builder $q) => $q->where('property_id', $filtres->propertyId))
            ->when($filtres->leaseId !== null, fn (Builder $q) => $q->where('lease_id', $filtres->leaseId))
            ->when($filtres->supplierPartyId !== null, fn (Builder $q) => $q->where('supplier_party_id', $filtres->supplierPartyId))
            ->when($filtres->origin !== null, fn (Builder $q) => $q->where('origin', $filtres->origin))
            ->when($filtres->dueFrom !== null || $filtres->dueTo !== null, fn (Builder $q) => $q->where(fn (Builder $groupe) => $groupe
                ->where(fn (Builder $echeance) => $this->inPeriod($echeance, 'due_on', $filtres))
                ->orWhereHas('visits', fn (Builder $visite) => $this->inPeriod($visite, 'scheduled_on', $filtres))))
            ->when($filtres->search !== null, fn (Builder $q) => $this->recherche->apply($q, (string) $filtres->search, $filtres->searchIn));
    }

    /**
     * Période semi-ouverte [due_from, due_to) sur la colonne donnée : l'échéance de l'intervention ou la date d'une visite.
     *
     * @template T of Model
     *
     * @param  Builder<T>  $requete
     */
    private function inPeriod(Builder $requete, string $colonne, InterventionFilters $filtres): void
    {
        $requete
            ->when($filtres->dueFrom !== null, fn (Builder $q) => $q->where($colonne, '>=', $filtres->dueFrom))
            ->when($filtres->dueTo !== null, fn (Builder $q) => $q->where($colonne, '<', $filtres->dueTo));
    }

    public function get(string $id): Intervention
    {
        return (Str::isUuid($id) ? Intervention::query()->whereKey($id)->first() : null) ?? throw ErrorCode::InterventionNotFound->problem();
    }

    public function detail(string $id): Intervention
    {
        $intervention = $this->get($id);
        $intervention->load(['events', 'files', 'visits', 'quotes.lines', 'approvals', 'invoices.taxes', 'invoices.allocations', 'invoices.payments', 'equipment', 'checklistItems']);

        return $intervention;
    }

    /**
     * @param  iterable<Intervention>  $interventions
     */
    public function lookups(iterable $interventions): Lookups
    {
        $parties = [];
        $lots = [];
        $biens = [];

        foreach ($interventions as $intervention) {
            if ($intervention->unit_id === null && $intervention->property_id !== null) {
                $biens[$intervention->property_id] = true;
            }

            if ($intervention->relationLoaded('quotes')) {
                foreach ($intervention->quotes as $devis) {
                    $parties[$devis->supplier_party_id] = true;
                }
            }

            foreach ([$intervention->supplier_party_id, $intervention->mandant_party_id, $intervention->reporter_party_id] as $partie) {
                if ($partie !== null) {
                    $parties[$partie] = true;
                }
            }

            if ($intervention->unit_id !== null) {
                $lots[$intervention->unit_id] = true;
            }
        }

        return new Lookups(
            array_map(fn ($partie): string => $partie->displayName, $parties === [] ? [] : $this->parties->findMany(array_keys($parties))),
            $lots === [] ? [] : $this->lots->findMany(array_keys($lots)),
            $biens === [] ? [] : array_map(fn ($bien): string => $bien->name, $this->lots->findProperties(array_keys($biens))),
        );
    }
}
