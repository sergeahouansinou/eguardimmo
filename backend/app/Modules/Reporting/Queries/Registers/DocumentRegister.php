<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Queries\Registers;

use App\Modules\Mandates\Enums\MandateStatus;
use App\Modules\Reporting\Data\DocumentRegisterFilters;
use App\Modules\Reporting\Support\Listing;
use App\Modules\Reporting\Support\Reading;
use App\Modules\Reporting\Support\SqlSearch;
use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use stdClass;

/**
 * La bibliothèque avec le libellé du rattachement et l'état des partages existants. Lecture seule : elle ne partage rien et
 * ne sert aucun contenu. `$partages` à false masque l'état des partages à qui ne peut pas les consulter.
 */
final readonly class DocumentRegister
{
    public const array VIEWS = ['active', 'archived'];

    public const array SORTS = ['filed_on', 'name', 'size'];

    public const array SEARCH_FIELDS = ['all', 'name', 'subject'];

    public const array SHARINGS = ['internal', 'mandant', 'tenant'];

    private const int SUBJECTS = 200;

    public function __construct(private Reading $lecture, private DocumentSubjects $sujets) {}

    /**
     * @return array{data: list<array<string, mixed>>, meta: array<string, mixed>, counts: array<string, int>, facets: array<string, mixed>}
     */
    public function of(DocumentRegisterFilters $filtres, CarbonImmutable $jour, bool $partages): array
    {
        $compteurs = [];

        foreach (self::VIEWS as $vue) {
            $compteurs[$vue] = $this->filtered($filtres, $vue, $partages)->count();
        }

        $colonne = ['filed_on' => 'd.created_at', 'name' => 'f.display_name', 'size' => 'f.size_bytes'][$filtres->sort];
        $sens = $filtres->descending ? 'desc' : 'asc';
        $requete = $this->filtered($filtres, $filtres->view, $partages)
            ->select([
                'd.id', 'd.kind', 'd.description', 'd.archived_at', 'd.lock_version', 'd.created_at', 'f.id as file_id', 'f.display_name',
                'f.mime_type', 'f.size_bytes', 'f.scan_status', 'f.subject_type', 'f.subject_id',
            ]);

        if ($partages) {
            $requete->selectSub(fn (Builder $q) => $this->sharedWithTenant($q)->selectRaw('count(*)'), 'tenant_shares')
                ->selectSub(fn (Builder $q) => $this->sharedWithMandant($q)->selectRaw('count(*)'), 'mandant_shares');
        }

        $lignes = array_values($requete->orderBy($colonne, $sens)->orderBy('d.id', $sens)->forPage($filtres->page, $filtres->perPage)->get()->all());

        return [
            'data' => $this->shape($lignes, $partages),
            'meta' => Listing::meta($filtres->page, $filtres->perPage, $compteurs[$filtres->view], $jour->toDateString()),
            'counts' => $compteurs,
            'facets' => ['subjects' => $this->attached()],
        ];
    }

    private function library(): Builder
    {
        return $this->lecture->table('library_documents', 'd')
            ->join('stored_files as f', fn ($j) => $j->on('f.id', '=', 'd.stored_file_id')->on('f.organization_id', '=', 'd.organization_id'));
    }

    private function filtered(DocumentRegisterFilters $filtres, string $vue, bool $partages): Builder
    {
        $requete = $this->library();
        $vue === 'archived' ? $requete->whereNotNull('d.archived_at') : $requete->whereNull('d.archived_at');

        if ($filtres->kind !== null) {
            $requete->where('d.kind', $filtres->kind);
        }

        if ($filtres->subjectType !== null) {
            $requete->where('f.subject_type', $filtres->subjectType)->where('f.subject_id', $filtres->subjectId);
        }

        if ($filtres->filedFrom !== null) {
            $requete->where('d.created_at', '>=', $filtres->filedFrom);
        }

        if ($filtres->filedTo !== null) {
            $requete->where('d.created_at', '<', CarbonImmutable::parse($filtres->filedTo)->addDay()->toDateString());
        }

        if ($partages && $filtres->sharing !== null) {
            match ($filtres->sharing) {
                'tenant' => $requete->whereExists(fn (Builder $q) => $this->sharedWithTenant($q->selectRaw('1'))),
                'mandant' => $requete->whereExists(fn (Builder $q) => $this->sharedWithMandant($q->selectRaw('1'))),
                default => $requete->whereNotExists(fn (Builder $q) => $this->sharedWithTenant($q->selectRaw('1')))
                    ->whereNotExists(fn (Builder $q) => $this->sharedWithMandant($q->selectRaw('1'))),
            };
        }

        if ($filtres->search !== null) {
            $terme = $filtres->search;
            $requete->where(function (Builder $q) use ($filtres, $terme): void {
                if ($filtres->searchIn !== 'subject') {
                    SqlSearch::orContains($q, ['f.display_name'], $terme);
                }

                if ($filtres->searchIn !== 'name') {
                    $this->sujets->orMatching($q, $terme);
                }
            });
        }

        return $requete;
    }

    private function sharedWithTenant(Builder $requete): Builder
    {
        return $requete->from('lease_documents as ld')
            ->whereColumn('ld.stored_file_id', 'f.id')->whereColumn('ld.organization_id', 'f.organization_id')->whereNull('ld.revoked_at');
    }

    /**
     * Mêmes conditions que ce que voit le mandant dans son espace.
     */
    private function sharedWithMandant(Builder $requete): Builder
    {
        return $requete->from('mandate_documents as md')
            ->join('mandates as mm', fn ($j) => $j->on('mm.id', '=', 'md.mandate_id')->on('mm.organization_id', '=', 'md.organization_id'))
            ->whereColumn('md.stored_file_id', 'f.id')->whereColumn('md.organization_id', 'f.organization_id')
            ->whereNotNull('md.shared_at')->whereNull('md.revoked_at')
            ->whereNull('mm.archived_at')->where('mm.status', '!=', MandateStatus::Draft->value);
    }

    /**
     * @param  list<stdClass>  $lignes
     * @return list<array<string, mixed>>
     */
    private function shape(array $lignes, bool $partages): array
    {
        $rattaches = array_values(array_filter($lignes, fn (stdClass $l): bool => $l->subject_type !== null));
        $libelles = $this->sujets->labels(array_map(fn (stdClass $l): array => [(string) $l->subject_type, (string) $l->subject_id], $rattaches));

        return array_map(fn (stdClass $l): array => [
            'id' => (string) $l->id,
            'kind' => (string) $l->kind,
            'description' => $l->description === null ? null : (string) $l->description,
            'archived_at' => $l->archived_at === null ? null : CarbonImmutable::parse((string) $l->archived_at)->toIso8601String(),
            'lock_version' => (int) $l->lock_version,
            'created_at' => CarbonImmutable::parse((string) $l->created_at)->toIso8601String(),
            'file' => [
                'id' => (string) $l->file_id,
                'name' => (string) $l->display_name,
                'mime_type' => (string) $l->mime_type,
                'size_bytes' => (int) $l->size_bytes,
                'scan_status' => (string) $l->scan_status,
            ],
            'subject' => $l->subject_type === null ? null : [
                'type' => (string) $l->subject_type,
                'id' => (string) $l->subject_id,
                'label' => $libelles["{$l->subject_type}:{$l->subject_id}"] ?? null,
            ],
            'sharing' => $partages ? ['mandant' => (int) $l->mandant_shares > 0, 'tenant' => (int) $l->tenant_shares > 0] : null,
        ], $lignes);
    }

    /**
     * Rattachements présents dans la bibliothèque, pour le filtre « Rattaché à ».
     *
     * @return list<array{type: string, id: string, label: string}>
     */
    private function attached(): array
    {
        $couples = array_values($this->library()->whereNotNull('f.subject_type')->select(['f.subject_type', 'f.subject_id'])->distinct()
            ->orderBy('f.subject_type')->orderBy('f.subject_id')->limit(self::SUBJECTS)->get()
            ->map(fn (stdClass $l): array => [(string) $l->subject_type, (string) $l->subject_id])->all());
        $libelles = $this->sujets->labels($couples);
        $options = [];

        foreach ($couples as [$type, $id]) {
            if (isset($libelles["{$type}:{$id}"])) {
                $options[] = ['type' => $type, 'id' => $id, 'label' => $libelles["{$type}:{$id}"]];
            }
        }

        usort($options, fn (array $a, array $b): int => strnatcasecmp($a['label'], $b['label']) ?: strcmp($a['id'], $b['id']));

        return $options;
    }
}
