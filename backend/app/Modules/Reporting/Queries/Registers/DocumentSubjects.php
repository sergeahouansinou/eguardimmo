<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Registers;

use App\Modules\Documents\Enums\SubjectType;
use App\Modules\Leases\Enums\LeasePartyRole;
use App\Modules\Organizations\PublicApi\OrganizationDirectory;
use App\Modules\Reporting\Support\Reading;
use App\Modules\Reporting\Support\SqlSearch;
use App\Shared\Tenancy\CurrentOrganization;
use Illuminate\Database\Query\Builder;
use stdClass;

/**
 * Libellés des objets auxquels un document est rattaché : un lot, une partie, un bail, un mandat ou l'agence.
 */
final readonly class DocumentSubjects
{
    public function __construct(
        private Reading $lecture,
        private CurrentOrganization $contexte,
        private OrganizationDirectory $organisations,
    ) {}

    /**
     * Ajoute en OU les documents dont le libellé de rattachement contient le terme ; `$f` est la table des fichiers.
     */
    public function orMatching(Builder $requete, string $terme): void
    {
        if (mb_stripos($this->organisationName(), $terme) !== false) {
            $requete->orWhere('f.subject_type', SubjectType::Organization->value);
        }

        $this->orSubject($requete, SubjectType::Unit, fn (Builder $q) => $q->from('units as u')
            ->join('properties as p', fn ($j) => $j->on('p.id', '=', 'u.property_id')->on('p.organization_id', '=', 'u.organization_id'))
            ->whereColumn('u.id', 'f.subject_id')->whereColumn('u.organization_id', 'f.organization_id')
            ->where(fn (Builder $n) => SqlSearch::orContains($n, ['u.reference', 'p.name'], $terme)));
        $this->orSubject($requete, SubjectType::Party, fn (Builder $q) => $q->from('parties as pa')
            ->whereColumn('pa.id', 'f.subject_id')->whereColumn('pa.organization_id', 'f.organization_id')
            ->where(fn (Builder $n) => SqlSearch::orContains($n, ['pa.display_name'], $terme)));
        $this->orSubject($requete, SubjectType::Mandate, fn (Builder $q) => $q->from('mandates as m')
            ->join('parties as pa', fn ($j) => $j->on('pa.id', '=', 'm.mandant_party_id')->on('pa.organization_id', '=', 'm.organization_id'))
            ->whereColumn('m.id', 'f.subject_id')->whereColumn('m.organization_id', 'f.organization_id')
            ->where(fn (Builder $n) => SqlSearch::orContains($n, ['m.reference', 'pa.display_name'], $terme)));
        $this->orSubject($requete, SubjectType::Lease, fn (Builder $q) => $q->from('leases as l')
            ->leftJoin('lease_parties as lp', fn ($j) => $j->on('lp.lease_id', '=', 'l.id')->on('lp.organization_id', '=', 'l.organization_id')->where('lp.role', LeasePartyRole::Tenant->value))
            ->leftJoin('parties as pa', fn ($j) => $j->on('pa.id', '=', 'lp.party_id')->on('pa.organization_id', '=', 'lp.organization_id'))
            ->whereColumn('l.id', 'f.subject_id')->whereColumn('l.organization_id', 'f.organization_id')
            ->where(fn (Builder $n) => SqlSearch::orContains($n, ['l.reference', 'pa.display_name'], $terme)));
    }

    /**
     * @param  list<array{string, string}>  $sujets  couples type et identifiant
     * @return array<string, string> par `type:identifiant`
     */
    public function labels(array $sujets): array
    {
        $parType = [];

        foreach ($sujets as [$type, $id]) {
            $parType[$type][] = $id;
        }

        $libelles = [];

        foreach ($parType as $type => $ids) {
            $trouves = match (SubjectType::tryFrom($type)) {
                SubjectType::Organization => [$this->contexte->id() => $this->organisationName()],
                SubjectType::Unit => $this->units($ids),
                SubjectType::Party => $this->pairs($this->lecture->table('parties')->whereIn('id', $ids)->get(['id', 'display_name as label'])->all()),
                SubjectType::Lease => $this->leases($ids),
                SubjectType::Mandate => $this->mandates($ids),
                default => [],
            };

            foreach ($trouves as $id => $libelle) {
                $libelles["{$type}:{$id}"] = $libelle;
            }
        }

        return $libelles;
    }

    private function orSubject(Builder $requete, SubjectType $type, callable $existe): void
    {
        $requete->orWhere(fn (Builder $q) => $q->where('f.subject_type', $type->value)->whereExists(function (Builder $s) use ($existe): void {
            $existe($s->selectRaw('1'));
        }));
    }

    private function organisationName(): string
    {
        return $this->organisations->names([$this->contexte->id()])[$this->contexte->id()] ?? '';
    }

    /**
     * @param  array<int, stdClass>  $lignes
     * @return array<string, string>
     */
    private function pairs(array $lignes): array
    {
        $paires = [];

        foreach ($lignes as $ligne) {
            $paires[(string) $ligne->id] = (string) $ligne->label;
        }

        return $paires;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function units(array $ids): array
    {
        $libelles = [];

        foreach ($this->lecture->table('units', 'u')
            ->join('properties as p', fn ($j) => $j->on('p.id', '=', 'u.property_id')->on('p.organization_id', '=', 'u.organization_id'))
            ->whereIn('u.id', $ids)->get(['u.id', 'u.reference', 'p.name']) as $lot) {
            $libelles[(string) $lot->id] = "{$lot->reference} · {$lot->name}";
        }

        return $libelles;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function leases(array $ids): array
    {
        $libelles = $this->pairs($this->lecture->table('leases')->whereIn('id', $ids)->get(['id', 'reference as label'])->all());
        $noms = [];

        foreach ($this->lecture->table('lease_parties', 'lp')
            ->join('parties as pa', fn ($j) => $j->on('pa.id', '=', 'lp.party_id')->on('pa.organization_id', '=', 'lp.organization_id'))
            ->whereIn('lp.lease_id', $ids)->where('lp.role', LeasePartyRole::Tenant->value)
            ->orderBy('pa.display_name')->get(['lp.lease_id', 'pa.display_name']) as $ligne) {
            $noms[(string) $ligne->lease_id][(string) $ligne->display_name] = (string) $ligne->display_name;
        }

        foreach ($noms as $bail => $locataires) {
            if (isset($libelles[$bail])) {
                $libelles[$bail] .= ' · '.implode(', ', $locataires);
            }
        }

        return $libelles;
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    private function mandates(array $ids): array
    {
        $libelles = [];

        foreach ($this->lecture->table('mandates', 'm')
            ->join('parties as pa', fn ($j) => $j->on('pa.id', '=', 'm.mandant_party_id')->on('pa.organization_id', '=', 'm.organization_id'))
            ->whereIn('m.id', $ids)->get(['m.id', 'm.reference', 'pa.display_name']) as $mandat) {
            $libelles[(string) $mandat->id] = "{$mandat->reference} · {$mandat->display_name}";
        }

        return $libelles;
    }
}
