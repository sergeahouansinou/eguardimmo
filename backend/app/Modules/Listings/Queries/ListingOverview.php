<?php

declare(strict_types=1);

namespace App\Modules\Listings\Queries;

use App\Modules\Geography\PublicApi\CityDirectory;
use App\Modules\Listings\Data\ListingOverviewFilters;
use App\Modules\Listings\Data\ListingViewData;
use App\Modules\Listings\Enums\LeadStatus;
use App\Modules\Listings\Enums\ListingStatus;
use App\Modules\Listings\Models\Listing;
use App\Modules\Listings\Models\ListingLead;
use App\Shared\Database\LikePattern;
use Carbon\CarbonImmutable;
use Illuminate\Database\Eloquent\Builder;

/**
 * Liste paginée des annonces de l'organisation, avec ses compteurs d'onglets et ses indicateurs.
 */
final readonly class ListingOverview
{
    public const array VIEWS = ['all', 'published', 'draft', 'archived'];

    public const array SORTS = ['created_at', 'title', 'price_minor'];

    public function __construct(private ListingViews $vues, private CityDirectory $villes) {}

    /**
     * @return array{items: list<array{listing: ListingViewData, leads: array{total: int, new: int}}>, total: int, counts: array<string, int>, kpis: array<string, int>, cities: list<array{id: string, label: string}>}
     */
    public function of(ListingOverviewFilters $filtres, CarbonImmutable $jour): array
    {
        $villes = $this->villes->findMany(array_values(Listing::query()->whereNotNull('city_id')->distinct()->pluck('city_id')->map(fn ($id): string => (string) $id)->all()));
        $filtrees = fn (): Builder => $this->filtered($filtres, array_map(fn ($v): string => $v->name, $villes));

        $parStatut = $filtrees()->toBase()->groupBy('status')->selectRaw('status, count(*) as total')->pluck('total', 'status');
        $compteurs = ['all' => (int) $parStatut->sum()];

        foreach (ListingStatus::cases() as $statut) {
            $compteurs[$statut->value] = (int) ($parStatut[$statut->value] ?? 0);
        }

        $sens = $filtres->descending ? 'desc' : 'asc';
        $colonne = ['created_at' => 'created_at', 'title' => 'title', 'price_minor' => 'price_minor'][$filtres->sort];
        /** @var list<Listing> $annonces */
        $annonces = array_values($filtrees()
            ->when($filtres->view !== 'all', fn (Builder $q) => $q->where('status', $filtres->view))
            ->orderByRaw("case when {$colonne} is null then 1 else 0 end")
            ->orderBy($colonne, $sens)->orderBy('id', $sens)
            ->forPage($filtres->page, $filtres->perPage)->get()->all());

        $demandes = $this->leads(array_map(fn (Listing $a): string => $a->id, $annonces));
        $items = [];

        foreach ($this->vues->many($annonces, false) as $vue) {
            $items[] = ['listing' => $vue, 'leads' => $demandes[$vue->id] ?? ['total' => 0, 'new' => 0]];
        }

        $options = [];

        foreach ($villes as $id => $ville) {
            $options[] = ['id' => (string) $id, 'label' => $ville->name];
        }

        usort($options, fn (array $a, array $b): int => strnatcasecmp($a['label'], $b['label']) ?: strcmp($a['id'], $b['id']));

        return [
            'items' => $items,
            'total' => $compteurs[$filtres->view],
            'counts' => $compteurs,
            'kpis' => [
                'published' => Listing::query()->where('status', ListingStatus::Published->value)->count(),
                'drafts' => Listing::query()->where('status', ListingStatus::Draft->value)->count(),
                'leads_this_month' => ListingLead::query()->where('created_at', '>=', $jour->startOfMonth()->toDateString())->count(),
                'leads_new' => ListingLead::query()->where('status', LeadStatus::New->value)->count(),
            ],
            'cities' => $options,
        ];
    }

    /**
     * @param  array<string, string>  $villes  noms des communes des annonces, par identifiant
     * @return Builder<Listing>
     */
    private function filtered(ListingOverviewFilters $filtres, array $villes): Builder
    {
        $requete = Listing::query()
            ->when($filtres->kind !== null, fn (Builder $q) => $q->where('kind', $filtres->kind?->value))
            ->when($filtres->cityId !== null, fn (Builder $q) => $q->where('city_id', $filtres->cityId))
            ->when($filtres->priceMin !== null, fn (Builder $q) => $q->where('price_minor', '>=', $filtres->priceMin))
            ->when($filtres->priceMax !== null, fn (Builder $q) => $q->where('price_minor', '<=', $filtres->priceMax));

        if ($filtres->search !== null) {
            $terme = $filtres->search;
            $communes = array_keys(array_filter($villes, fn (string $nom): bool => mb_stripos($nom, $terme) !== false));

            $requete->where(function (Builder $q) use ($terme, $communes): void {
                $q->whereIn('city_id', $communes);

                foreach (['title', 'neighbourhood', 'public_ref'] as $colonne) {
                    $q->orWhereRaw("lower({$colonne}) like ? escape '!'", [LikePattern::contains($terme)]);
                }
            });
        }

        return $requete;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, array{total: int, new: int}>
     */
    private function leads(array $ids): array
    {
        $demandes = [];

        foreach (ListingLead::query()->whereIn('listing_id', $ids)->toBase()->groupBy('listing_id', 'status')
            ->selectRaw('listing_id, status, count(*) as total')->get() as $ligne) {
            $id = (string) $ligne->listing_id;
            $demandes[$id] ??= ['total' => 0, 'new' => 0];
            $demandes[$id]['total'] += (int) $ligne->total;

            if ($ligne->status === LeadStatus::New->value) {
                $demandes[$id]['new'] += (int) $ligne->total;
            }
        }

        return $demandes;
    }
}
