<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Registers;

use App\Modules\Catalog\Enums\CertificateTypeSemantic;
use App\Modules\Catalog\Enums\UnitTypeSemantic;
use App\Modules\Catalog\Enums\VocabularyKey;
use App\Modules\Catalog\PublicApi\TermDirectory;
use App\Modules\Leases\Enums\InsuranceSubmissionStatus;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Leases\Enums\LeaseStatus;
use App\Modules\Leases\PublicApi\LeaseInsurances;
use App\Modules\Reporting\Data\InsuranceRegisterFilters;
use App\Modules\Reporting\Support\Listing;
use App\Modules\Reporting\Support\Reading;
use App\Modules\Reporting\Support\SqlSearch;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;
use stdClass;

/**
 * Assurance habitation des logements loués (ou sur le point de l'être), une ligne par bail, paginée en base.
 * L'assureur d'un dépôt est chiffré : il se lit et se cherche par le module Leases, jamais en SQL.
 */
final readonly class InsuranceRegister
{
    public const array VIEWS = ['to_process', 'all'];

    public const array STATES = ['conforming', 'expiring', 'missing'];

    public const array SORTS = ['tenant', 'unit', 'property', 'ends_on'];

    public const array SEARCH_FIELDS = ['all', 'tenant', 'property', 'insurer'];

    public const int SOON_DAYS = 30;

    private const int REMINDER_INTERVAL_DAYS = 7;

    private const int NAMES = 3;

    private const int REMINDABLE = 100;

    public function __construct(
        private Reading $lecture,
        private TermDirectory $termes,
        private LeaseInsurances $assurances,
    ) {}

    /**
     * @return array{total: int, conforming: int, missing: int, expiring: int, to_process: int, pending_submissions: int}
     */
    public function summary(CarbonImmutable $jour): array
    {
        $parEtat = $this->rows($jour)->groupBy('state')->selectRaw('state, count(*) as total')->pluck('total', 'state');

        return [
            'total' => (int) $parEtat->sum(),
            'conforming' => (int) ($parEtat['conforming'] ?? 0),
            'missing' => (int) ($parEtat['missing'] ?? 0),
            'expiring' => (int) ($parEtat['expiring'] ?? 0),
            'to_process' => $this->toProcess($this->rows($jour))->count(),
            'pending_submissions' => $this->rows($jour)->whereNotNull('pending_id')->count(),
        ];
    }

    /**
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>, counts: array<string, int>, kpis: array<string, mixed>, facets: array<string, mixed>}
     */
    public function of(InsuranceRegisterFilters $filtres, CarbonImmutable $jour): array
    {
        $retenus = fn (): Builder => $this->filtered($filtres, $jour);
        $compteurs = ['to_process' => $this->toProcess($retenus())->count(), 'all' => $retenus()->count()];
        $requete = $filtres->view === 'to_process' ? $this->toProcess($retenus()) : $retenus();
        $colonne = ['tenant' => 'tenant_name', 'unit' => 'unit_reference', 'property' => 'property_name', 'ends_on' => 'ends_on'][$filtres->sort];
        $sens = $filtres->descending ? 'desc' : 'asc';

        $lignes = array_values($requete
            ->orderByRaw("case when {$colonne} is null then 1 else 0 end")
            ->orderBy($colonne, $sens)->orderBy('tenant_name')->orderBy('lease_id')
            ->forPage($filtres->page, $filtres->perPage)->get()->all());

        return [
            'data' => $this->shape($lignes, $jour),
            'meta' => Listing::meta($filtres->page, $filtres->perPage, $compteurs[$filtres->view], $jour->toDateString()),
            'counts' => $compteurs,
            'kpis' => $this->kpis($jour),
            'facets' => ['properties' => $this->properties($jour)],
        ];
    }

    private function filtered(InsuranceRegisterFilters $filtres, CarbonImmutable $jour): Builder
    {
        $base = $this->base($jour);

        if ($filtres->propertyId !== null) {
            $base->where('p.id', $filtres->propertyId);
        }

        $requete = $this->wrap($base, $jour);

        if ($filtres->search !== null) {
            $this->search($requete, $filtres->searchIn, $filtres->search, $jour);
        }

        if ($filtres->state !== null) {
            $requete->where('state', $filtres->state);
        }

        if ($filtres->endsFrom !== null) {
            $requete->where('ends_on', '>=', $filtres->endsFrom);
        }

        if ($filtres->endsTo !== null) {
            $requete->where('ends_on', '<', CarbonImmutable::parse($filtres->endsTo)->addDay()->toDateString());
        }

        return $requete;
    }

    private function rows(CarbonImmutable $jour): Builder
    {
        return $this->wrap($this->base($jour), $jour);
    }

    private function toProcess(Builder $requete): Builder
    {
        return $requete->where(fn (Builder $q) => $q->whereIn('state', ['missing', 'expiring'])->orWhereNotNull('pending_id'));
    }

    /**
     * Baux non finis dont le lot principal est un logement : la définition des listes de la location.
     */
    private function base(CarbonImmutable $jour): Builder
    {
        $demain = $jour->addDay()->toDateString();
        $logements = array_map(fn ($terme): string => $terme->id, $this->termes->bySemanticKey(VocabularyKey::UnitType, UnitTypeSemantic::Residential->value));
        $pieces = array_map(fn ($terme): string => $terme->id, $this->termes->bySemanticKey(VocabularyKey::CertificateType, CertificateTypeSemantic::HomeInsurance->value));

        $couverture = fn (Builder $q) => $q->from('certificates as c')
            ->whereColumn('c.organization_id', 'l.organization_id')->whereColumn('c.subject_id', 'l.id')
            ->where('c.subject_type', 'lease')->whereIn('c.certificate_type_term_id', $pieces)
            ->whereNotExists(fn (Builder $r) => $r->selectRaw('1')->from('certificates as r')
                ->whereColumn('r.replaces_id', 'c.id')->whereColumn('r.organization_id', 'c.organization_id'));
        $depots = fn (Builder $q) => $q->from('lease_insurance_submissions as s')
            ->whereColumn('s.organization_id', 'l.organization_id')->whereColumn('s.lease_id', 'l.id');

        return $this->lecture->table('leases', 'l')
            ->join('lease_units as lu', fn ($j) => $j->on('lu.lease_id', '=', 'l.id')->on('lu.organization_id', '=', 'l.organization_id'))
            ->join('units as u', fn ($j) => $j->on('u.id', '=', 'lu.unit_id')->on('u.organization_id', '=', 'lu.organization_id'))
            ->join('properties as p', fn ($j) => $j->on('p.id', '=', 'u.property_id')->on('p.organization_id', '=', 'u.organization_id'))
            ->whereIn('l.status', [LeaseStatus::Signed->value, LeaseStatus::Terminated->value])
            ->where(fn (Builder $q) => $q->where('l.status', '!=', LeaseStatus::Terminated->value)->orWhereNotNull('l.ends_on'))
            ->where(fn (Builder $q) => $q->whereNull('l.ends_on')->orWhere('l.ends_on', '>=', $demain))
            ->where(fn (Builder $q) => $q->whereNull('l.notice_departure_on')->orWhere('l.notice_departure_on', '>=', $demain))
            ->where('lu.is_main', true)
            ->where(fn (Builder $q) => $q->where('lu.valid_from', '<', $demain)->orWhereColumn('lu.valid_from', '<=', 'l.starts_on'))
            ->where(fn (Builder $q) => $q->whereNull('lu.valid_to')->orWhere('lu.valid_to', '>=', $demain))
            ->whereIn('u.unit_type_term_id', $logements)
            ->select([
                'l.id as lease_id', 'l.organization_id', 'l.reference as lease_reference', 'u.id as unit_id', 'u.reference as unit_reference',
                'p.id as property_id', 'p.name as property_name', 'p.address',
                'p.address->line1 as address_line1', 'p.address->city as address_city', 'p.address->postal_code as address_postal_code',
            ])
            ->selectSub(fn (Builder $q) => $couverture($q)->selectRaw('count(*)')->whereNull('c.expires_on'), 'open_count')
            ->selectSub(fn (Builder $q) => $couverture($q)->selectRaw('max(c.expires_on)'), 'cover_until')
            ->selectSub(fn (Builder $q) => $depots($q)->select('s.id')->where('s.status', InsuranceSubmissionStatus::Pending->value)->orderByDesc('s.id')->limit(1), 'pending_id')
            ->selectSub(fn (Builder $q) => $depots($q)->select('s.status')->where('s.status', '!=', InsuranceSubmissionStatus::Withdrawn->value)->orderByDesc('s.id')->limit(1), 'last_status')
            ->selectSub(fn (Builder $q) => $q->from('lease_insurance_reminders as m')
                ->whereColumn('m.organization_id', 'l.organization_id')->whereColumn('m.lease_id', 'l.id')->selectRaw('max(m.sent_at)'), 'last_reminded_at')
            ->selectSub(fn (Builder $q) => $this->tenants($q, $demain)->whereColumn('lp.lease_id', 'l.id')->whereColumn('lp.organization_id', 'l.organization_id')->selectRaw('min(pa.display_name)'), 'tenant_name');
    }

    private function tenants(Builder $requete, string $demain): Builder
    {
        return $this->activeTenants($requete->from('lease_parties as lp'), $demain);
    }

    private function activeTenants(Builder $requete, string $demain): Builder
    {
        return $requete
            ->join('parties as pa', fn ($j) => $j->on('pa.id', '=', 'lp.party_id')->on('pa.organization_id', '=', 'lp.organization_id'))
            ->where('lp.role', LeasePartyRole::Tenant->value)
            ->where(fn (Builder $q) => $q->whereNull('lp.valid_to')->orWhere('lp.valid_to', '>=', $demain));
    }

    private function wrap(Builder $base, CarbonImmutable $jour): Builder
    {
        $etats = DB::query()->fromSub($base, 'b')->select('b.*')
            ->selectRaw('case when open_count > 0 then null else cover_until end as ends_on')
            ->selectRaw(
                "case when open_count > 0 then 'conforming' when cover_until is null or cover_until < ? then 'missing' when cover_until < ? then 'expiring' else 'conforming' end as state",
                [$jour->toDateString(), $jour->addDays(self::SOON_DAYS + 1)->toDateString()],
            );

        return DB::query()->fromSub($etats, 'registre');
    }

    private function search(Builder $requete, string $champ, string $terme, CarbonImmutable $jour): void
    {
        $assureurs = [];

        if ($champ === 'all' || $champ === 'insurer') {
            $baux = array_values($this->base($jour)->pluck('lease_id')->map(fn ($id): string => (string) $id)->all());

            foreach ($this->assurances->insurers($baux) as $bail => $nom) {
                if (Listing::found([$nom], $terme)) {
                    $assureurs[] = $bail;
                }
            }
        }

        $requete->where(function (Builder $q) use ($champ, $terme, $assureurs, $jour): void {
            $q->whereIn('lease_id', $assureurs);

            if ($champ === 'all' || $champ === 'tenant') {
                $q->orWhereExists(fn (Builder $s) => $this->tenants($s, $jour->addDay()->toDateString())->selectRaw('1')
                    ->whereColumn('lp.lease_id', 'registre.lease_id')->whereColumn('lp.organization_id', 'registre.organization_id')
                    ->where(fn (Builder $n) => SqlSearch::orContains($n, ['pa.display_name'], $terme)));
            }

            if ($champ === 'all' || $champ === 'property') {
                SqlSearch::orContains($q, ['unit_reference', 'property_name', 'address_line1', 'address_city', 'address_postal_code'], $terme);
            }
        });
    }

    /**
     * @param  list<stdClass>  $lignes
     * @return list<array<string, mixed>>
     */
    private function shape(array $lignes, CarbonImmutable $jour): array
    {
        $baux = array_map(fn (stdClass $l): string => (string) $l->lease_id, $lignes);
        $locataires = [];

        foreach ($this->activeTenants($this->lecture->table('lease_parties', 'lp'), $jour->addDay()->toDateString())->whereIn('lp.lease_id', $baux)
            ->orderBy('pa.display_name')->orderBy('pa.id')->get(['lp.lease_id', 'pa.id', 'pa.display_name']) as $l) {
            $locataires[(string) $l->lease_id][] = ['id' => (string) $l->id, 'display_name' => (string) $l->display_name];
        }

        $assureurs = [...$this->issuers($baux), ...$this->assurances->insurers($baux)];
        $seuil = $jour->subDays(self::REMINDER_INTERVAL_DAYS);

        return array_map(function (stdClass $l) use ($locataires, $assureurs, $seuil): array {
            $bail = (string) $l->lease_id;
            $relance = $l->last_reminded_at === null ? null : CarbonImmutable::parse((string) $l->last_reminded_at);

            return [
                'lease' => ['id' => $bail, 'reference' => (string) $l->lease_reference],
                'tenants' => $locataires[$bail] ?? [],
                'unit' => [
                    'id' => (string) $l->unit_id,
                    'reference' => (string) $l->unit_reference,
                    'property' => ['id' => (string) $l->property_id, 'name' => (string) $l->property_name],
                    'address' => json_decode((string) $l->address, true),
                ],
                'insurer' => $assureurs[$bail] ?? null,
                'ends_on' => $l->ends_on === null ? null : substr((string) $l->ends_on, 0, 10),
                'state' => (string) $l->state,
                'rejected' => $l->state === 'missing' && $l->last_status === InsuranceSubmissionStatus::Rejected->value,
                'pending_submission_id' => $l->pending_id === null ? null : (string) $l->pending_id,
                'last_reminded_at' => $relance?->toIso8601String(),
                'remind_available_on' => $relance !== null && $relance->greaterThan($seuil) ? $relance->addDays(self::REMINDER_INTERVAL_DAYS)->toDateString() : null,
            ];
        }, $lignes);
    }

    /**
     * Émetteur d'une attestation enregistrée par l'équipe, sans dépôt du locataire.
     *
     * @param  list<string>  $baux
     * @return array<string, string> par bail
     */
    private function issuers(array $baux): array
    {
        return $this->lecture->table('certificates', 'c')
            ->join('parties as pa', fn ($j) => $j->on('pa.id', '=', 'c.issuer_party_id')->on('pa.organization_id', '=', 'c.organization_id'))
            ->where('c.subject_type', 'lease')->whereIn('c.subject_id', $baux)->orderBy('c.id')
            ->pluck('pa.display_name', 'c.subject_id')->map(fn ($nom): string => (string) $nom)->all();
    }

    /**
     * Indicateurs de tous les baux suivis, hors filtres.
     *
     * @return array<string, mixed>
     */
    private function kpis(CarbonImmutable $jour): array
    {
        $resume = $this->summary($jour);
        $noms = fn (string $etat): array => array_values($this->rows($jour)->where('state', $etat)->whereNotNull('tenant_name')
            ->orderBy('tenant_name')->limit(self::NAMES)->pluck('tenant_name')->map(fn ($nom): string => (string) $nom)->all());

        return [
            'total' => $resume['total'],
            'conforming' => $resume['conforming'],
            'missing' => [
                'count' => $resume['missing'],
                'names' => $noms('missing'),
                'lease_ids' => array_values($this->rows($jour)->where('state', 'missing')->orderBy('tenant_name')->orderBy('lease_id')
                    ->limit(self::REMINDABLE)->pluck('lease_id')->map(fn ($id): string => (string) $id)->all()),
            ],
            'expiring' => ['count' => $resume['expiring'], 'names' => $noms('expiring'), 'days' => self::SOON_DAYS],
            'reminders_this_month' => $this->lecture->table('lease_insurance_reminders')
                ->where('sent_at', '>=', $jour->startOfMonth()->toDateString())->count(),
            'pending_submissions' => $resume['pending_submissions'],
        ];
    }

    /**
     * @return list<array{id: string, label: string}>
     */
    private function properties(CarbonImmutable $jour): array
    {
        return array_values($this->rows($jour)->select(['property_id', 'property_name'])->distinct()->orderBy('property_name')->orderBy('property_id')->get()
            ->map(fn (stdClass $l): array => ['id' => (string) $l->property_id, 'label' => (string) $l->property_name])->all());
    }
}
