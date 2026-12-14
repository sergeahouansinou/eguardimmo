<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Registers;

use App\Modules\Catalog\Enums\ContactCategorySemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Reporting\Data\ContactRegisterFilters;
use App\Modules\Reporting\Support\Listing;
use App\Modules\Reporting\Support\Reading;
use App\Modules\Reporting\Support\SqlSearch;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use stdClass;

/**
 * Annuaire paginé en base, avec la catégorie, les coordonnées principales et les biens suivis. `$garanties` à false ignore les
 * cautions des baux pour qui ne peut pas les consulter.
 */
final readonly class ContactRegister
{
    public const array SCOPES = ['directory', 'all'];

    public const array VIEWS = ['all', 'craftsman', 'syndic', 'guarantor', 'other'];

    public const array STATUSES = ['active', 'archived'];

    public const array SORTS = ['name', 'profession'];

    public const array SEARCH_FIELDS = ['all', 'name', 'phone', 'email'];

    private const int PROFESSIONS = 200;

    public function __construct(private Reading $lecture, private TermDirectory $termes) {}

    /**
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>, counts: array<string, int>, facets: array<string, mixed>}
     */
    public function of(ContactRegisterFilters $filtres, CarbonImmutable $jour, bool $garanties): array
    {
        $compteurs = [];

        foreach (self::VIEWS as $vue) {
            $compteurs[$vue] = $this->view($this->filtered($filtres, $jour, $garanties), $vue, $jour, $garanties)->count();
        }

        $colonne = ['name' => 'pa.display_name', 'profession' => 'pa.profession'][$filtres->sort];
        $sens = $filtres->descending ? 'desc' : 'asc';
        $lignes = array_values($this->view($this->filtered($filtres, $jour, $garanties), $filtres->view, $jour, $garanties)
            ->orderByRaw("case when {$colonne} is null then 1 else 0 end")
            ->orderBy($colonne, $sens)->orderBy('pa.display_name')->orderBy('pa.id')
            ->forPage($filtres->page, $filtres->perPage)
            ->get(['pa.id', 'pa.display_name', 'pa.kind', 'pa.profession', 'pa.archived_at'])->all());

        return [
            'data' => $this->shape($lignes, $jour, $garanties),
            'meta' => Listing::meta($filtres->page, $filtres->perPage, $compteurs[$filtres->view], $jour->toDateString()),
            'counts' => $compteurs,
            'facets' => $this->facets($jour, $garanties),
        ];
    }

    private function filtered(ContactRegisterFilters $filtres, CarbonImmutable $jour, bool $garanties): Builder
    {
        $requete = $this->lecture->table('parties', 'pa')->whereNull('pa.anonymized_at');
        $filtres->status === 'archived' ? $requete->whereNotNull('pa.archived_at') : $requete->whereNull('pa.archived_at');

        if ($filtres->scope === 'directory') {
            $requete->where(function (Builder $q) use ($jour, $garanties): void {
                $q->whereExists(fn (Builder $s) => $this->categorized($s))
                    ->orWhere(fn (Builder $libre) => $libre
                        ->whereNotExists(fn (Builder $s) => $this->linked($s, 'lease_parties', 'party_id'))
                        ->whereNotExists(fn (Builder $s) => $this->linked($s, 'mandates', 'mandant_party_id')));

                if ($garanties) {
                    $q->orWhereExists(fn (Builder $s) => $this->guarantees($s, $jour));
                }
            });
        }

        if ($filtres->categoryId !== null) {
            $requete->whereExists(fn (Builder $s) => $this->categorized($s)->where('cc.contact_category_term_id', $filtres->categoryId));
        }

        if ($filtres->profession !== null) {
            $requete->where('pa.profession', $filtres->profession);
        }

        if ($filtres->propertyId !== null) {
            $bien = $filtres->propertyId;
            $requete->where(function (Builder $q) use ($bien, $jour, $garanties): void {
                $q->whereExists(fn (Builder $s) => $this->linked($s, 'property_contacts', 'party_id')->where('x.property_id', $bien));

                if ($garanties) {
                    $q->orWhereExists(fn (Builder $s) => $this->guarantees($s, $jour)
                        ->join('lease_units as lu', fn ($j) => $j->on('lu.lease_id', '=', 'g.lease_id')->on('lu.organization_id', '=', 'g.organization_id'))
                        ->join('units as u', fn ($j) => $j->on('u.id', '=', 'lu.unit_id')->on('u.organization_id', '=', 'lu.organization_id'))
                        ->where('u.property_id', $bien));
                }
            });
        }

        if ($filtres->search !== null) {
            $this->search($requete, $filtres->searchIn, $filtres->search);
        }

        return $requete;
    }

    private function search(Builder $requete, string $champ, string $terme): void
    {
        $numero = ltrim((string) preg_replace('/[\s.\-()]+/', '', $terme), '0');

        $requete->where(function (Builder $q) use ($champ, $terme, $numero): void {
            if ($champ === 'all' || $champ === 'name') {
                SqlSearch::orContains($q, ['pa.display_name', 'pa.company_name'], $terme);
            }

            foreach (['phone' => $numero, 'email' => $terme] as $type => $valeur) {
                if (($champ === 'all' || $champ === $type) && $valeur !== '') {
                    $q->orWhereExists(fn (Builder $s) => $this->linked($s, 'contact_points', 'party_id')->where('x.type', $type)
                        ->where(fn (Builder $n) => SqlSearch::orContains($n, ['x.value'], $valeur)));
                }
            }
        });
    }

    private function view(Builder $requete, string $vue, CarbonImmutable $jour, bool $garanties): Builder
    {
        $artisans = $this->categoryIds(ContactCategorySemantic::Craftsman);
        $syndics = $this->categoryIds(ContactCategorySemantic::Syndic);

        match ($vue) {
            'craftsman' => $requete->whereExists(fn (Builder $s) => $this->categorized($s)->whereIn('cc.contact_category_term_id', $artisans)),
            'syndic' => $requete->whereExists(fn (Builder $s) => $this->categorized($s)->whereIn('cc.contact_category_term_id', $syndics)),
            'guarantor' => $garanties ? $requete->whereExists(fn (Builder $s) => $this->guarantees($s, $jour)) : $requete->whereRaw('1 = 0'),
            'other' => $requete
                ->whereNotExists(fn (Builder $s) => $this->categorized($s)->whereIn('cc.contact_category_term_id', [...$artisans, ...$syndics]))
                ->when($garanties, fn (Builder $q) => $q->whereNotExists(fn (Builder $s) => $this->guarantees($s, $jour))),
            default => null,
        };

        return $requete;
    }

    /**
     * @return list<string>
     */
    private function categoryIds(ContactCategorySemantic $sens): array
    {
        return array_map(fn ($terme): string => $terme->id, $this->termes->bySemanticKey(VocabularyKey::ContactCategory, $sens->value));
    }

    private function categorized(Builder $requete): Builder
    {
        return $requete->selectRaw('1')->from('party_contact_categories as cc')
            ->whereColumn('cc.party_id', 'pa.id')->whereColumn('cc.organization_id', 'pa.organization_id');
    }

    private function linked(Builder $requete, string $table, string $colonne): Builder
    {
        return $requete->selectRaw('1')->from("{$table} as x")
            ->whereColumn("x.{$colonne}", 'pa.id')->whereColumn('x.organization_id', 'pa.organization_id');
    }

    private function guarantees(Builder $requete, CarbonImmutable $jour): Builder
    {
        return $this->activeGuarantees($requete->selectRaw('1')->from('lease_parties as g'), $jour)
            ->whereColumn('g.party_id', 'pa.id')->whereColumn('g.organization_id', 'pa.organization_id');
    }

    private function guarantorLines(CarbonImmutable $jour): Builder
    {
        return $this->activeGuarantees($this->lecture->table('lease_parties', 'g'), $jour);
    }

    private function activeGuarantees(Builder $requete, CarbonImmutable $jour): Builder
    {
        $demain = $jour->addDay()->toDateString();

        return $requete
            ->join('leases as gl', fn ($j) => $j->on('gl.id', '=', 'g.lease_id')->on('gl.organization_id', '=', 'g.organization_id'))
            ->where('g.role', LeasePartyRole::Guarantor->value)->where('gl.status', '!=', LeaseStatus::Cancelled->value)
            ->where(fn (Builder $q) => $q->whereNull('g.valid_to')->orWhere('g.valid_to', '>=', $demain));
    }

    /**
     * @param  list<stdClass>  $lignes
     * @return list<array<string, mixed>>
     */
    private function shape(array $lignes, CarbonImmutable $jour, bool $garanties): array
    {
        $ids = array_map(fn (stdClass $l): string => (string) $l->id, $lignes);
        $rattachements = $this->lecture->table('party_contact_categories')->whereIn('party_id', $ids)->orderBy('id')->get(['party_id', 'contact_category_term_id']);
        $termes = $this->termes->findMany(array_values($rattachements->pluck('contact_category_term_id')->map(fn ($id): string => (string) $id)->all()), VocabularyKey::ContactCategory);
        $categories = [];

        foreach ($rattachements as $ligne) {
            $terme = $termes[(string) $ligne->contact_category_term_id];
            $categories[(string) $ligne->party_id][] = ['id' => $terme->id, 'key' => $terme->key, 'label' => $terme->label(), 'semantic_key' => $terme->semanticKey];
        }

        $points = [];

        foreach ($this->lecture->table('contact_points')->whereIn('party_id', $ids)->where('is_primary', true)->get(['party_id', 'type', 'value']) as $point) {
            $points[(string) $point->party_id][(string) $point->type] = $point->value === null ? null : (string) $point->value;
        }

        $biens = $this->followed($ids, $jour, $garanties);
        $cautions = $garanties
            ? $this->guarantorLines($jour)->whereIn('g.party_id', $ids)->pluck('g.party_id')->map(fn ($id): string => (string) $id)->all()
            : [];

        return array_map(function (stdClass $l) use ($categories, $points, $biens, $cautions): array {
            $id = (string) $l->id;
            $suivis = array_values($biens[$id] ?? []);

            return [
                'id' => $id,
                'display_name' => (string) $l->display_name,
                'kind' => (string) $l->kind,
                'profession' => $l->profession === null ? null : (string) $l->profession,
                'is_archived' => $l->archived_at !== null,
                'categories' => $categories[$id] ?? [],
                'is_guarantor' => in_array($id, $cautions, true),
                'phone' => $points[$id]['phone'] ?? null,
                'email' => $points[$id]['email'] ?? null,
                'properties' => ['count' => count($suivis), 'label' => count($suivis) === 1 ? $suivis[0] : null],
            ];
        }, $lignes);
    }

    /**
     * Lots (ou immeubles entiers) rattachés à chaque contact, et lots des baux qu'il garantit.
     *
     * @param  list<string>  $ids
     * @return array<string, array<string, string>> par contact, libellé par lot ou immeuble
     */
    private function followed(array $ids, CarbonImmutable $jour, bool $garanties): array
    {
        $suivis = [];

        foreach ($this->lecture->table('property_contacts', 'pc')
            ->join('properties as p', fn ($j) => $j->on('p.id', '=', 'pc.property_id')->on('p.organization_id', '=', 'pc.organization_id'))
            ->leftJoin('units as u', fn ($j) => $j->on('u.id', '=', 'pc.unit_id')->on('u.organization_id', '=', 'pc.organization_id'))
            ->whereIn('pc.party_id', $ids)->get(['pc.party_id', 'pc.property_id', 'pc.unit_id', 'p.name', 'u.reference']) as $lien) {
            $suivis[(string) $lien->party_id][(string) ($lien->unit_id ?? $lien->property_id)] = (string) ($lien->reference ?? $lien->name);
        }

        if (! $garanties) {
            return $suivis;
        }

        foreach ($this->guarantorLines($jour)
            ->join('lease_units as lu', fn ($j) => $j->on('lu.lease_id', '=', 'g.lease_id')->on('lu.organization_id', '=', 'g.organization_id'))
            ->join('units as u', fn ($j) => $j->on('u.id', '=', 'lu.unit_id')->on('u.organization_id', '=', 'lu.organization_id'))
            ->whereIn('g.party_id', $ids)->get(['g.party_id', 'u.id', 'u.reference']) as $lot) {
            $suivis[(string) $lot->party_id][(string) $lot->id] = (string) $lot->reference;
        }

        return $suivis;
    }

    /**
     * @return array<string, mixed>
     */
    private function facets(CarbonImmutable $jour, bool $garanties): array
    {
        $categories = $this->termes->findMany(array_values($this->lecture->table('party_contact_categories')->distinct()
            ->pluck('contact_category_term_id')->map(fn ($id): string => (string) $id)->all()), VocabularyKey::ContactCategory);
        $biens = $this->lecture->table('property_contacts')->distinct()->pluck('property_id')->all();

        if ($garanties) {
            $biens = [...$biens, ...$this->guarantorLines($jour)
                ->join('lease_units as lu', fn ($j) => $j->on('lu.lease_id', '=', 'g.lease_id')->on('lu.organization_id', '=', 'g.organization_id'))
                ->join('units as u', fn ($j) => $j->on('u.id', '=', 'lu.unit_id')->on('u.organization_id', '=', 'lu.organization_id'))
                ->distinct()->pluck('u.property_id')->all()];
        }

        $libelles = [];

        foreach ($this->lecture->table('properties')->whereIn('id', array_values(array_unique($biens)))->get(['id', 'name']) as $bien) {
            $libelles[(string) $bien->id] = (string) $bien->name;
        }

        return [
            'categories' => Listing::options(array_combine(
                array_keys($categories),
                array_map(fn ($terme): string => $terme->label(), array_values($categories)),
            )),
            'properties' => Listing::options($libelles),
            'professions' => array_values($this->lecture->table('parties')->whereNull('anonymized_at')->whereNull('archived_at')->whereNotNull('profession')
                ->distinct()->orderBy('profession')->limit(self::PROFESSIONS)->pluck('profession')->map(fn ($p): string => (string) $p)->all()),
        ];
    }
}
