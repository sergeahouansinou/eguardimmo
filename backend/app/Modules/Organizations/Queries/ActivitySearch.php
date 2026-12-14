<?php

declare(strict_types=1);

namespace App\Modules\Organizations\Queries;

use App\Modules\Identity\Models\User;
use App\Modules\Organizations\Data\ActivityFilters;
use App\Modules\Organizations\Models\OrganizationMember;
use App\Modules\Organizations\Support\ActivityCatalog;
use App\Shared\Audit\AuditLogBuilder;
use App\Shared\Audit\AuditSubjectLabels;
use App\Shared\Database\LikePattern;
use App\Shared\Tenancy\CurrentOrganization;
use Closure;
use Illuminate\Support\Str;

/**
 * Recherche du journal : libellé de l'action, référence de l'objet ou nom d'un membre de l'équipe. Les détails ne sont pas cherchés.
 */
final class ActivitySearch
{
    public const array FIELDS = ['all', 'action', 'object', 'actor'];

    private const string SYSTEME = 'systeme';

    /** @var array<string, array{list<array{string, string|null}>, array<string, list<string>>, list<string>, bool}> */
    private array $resolus = [];

    public function __construct(private readonly AuditSubjectLabels $objets, private readonly CurrentOrganization $contexte) {}

    /**
     * La recherche n'est résolue qu'une fois par jeu de filtres, hors groupe : liste, compteurs et pages d'export la partagent.
     *
     * @param  Closure(): AuditLogBuilder  $candidats  sélection sans groupe ni recherche
     */
    public function apply(AuditLogBuilder $requete, ActivityFilters $filtres, Closure $candidats): void
    {
        $cle = serialize([$this->contexte->id(), $filtres->withoutGroup()]);
        [$actions, $references, $auteurs, $systeme] = $this->resolus[$cle] ??= $this->resoudre($candidats, (string) $filtres->search, $filtres->searchField);

        $requete->where(function ($q) use ($actions, $references, $auteurs, $systeme): void {
            $q->whereRaw('1 = 0');

            foreach ($actions as [$action, $type]) {
                $q->orWhere(fn ($c) => $c->where('action', $action)->where('subject_type', $type));
            }

            foreach ($references as $type => $ids) {
                $q->orWhere(fn ($c) => $c->where('subject_type', $type)->whereIn('subject_id', $ids));
            }

            if ($auteurs !== []) {
                $q->orWhere(function ($c) use ($auteurs): void {
                    $c->whereIn('actor_user_id', $auteurs);

                    foreach (['%.tenant.%', '%.owner.%', '%.console.%'] as $espace) {
                        $c->whereRaw("coalesce(route, '') not like ?", [$espace]);
                    }
                });
            }

            if ($systeme) {
                $q->orWhereNull('actor_user_id');
            }
        });
    }

    /**
     * @param  Closure(): AuditLogBuilder  $candidats
     * @return array{list<array{string, string|null}>, array<string, list<string>>, list<string>, bool}
     */
    private function resoudre(Closure $candidats, string $terme, string $champ): array
    {
        $tous = $champ === 'all';

        return [
            $tous || $champ === 'action' ? $this->actions($candidats(), $terme) : [],
            $tous || $champ === 'object' ? $this->objets->matching($terme) : [],
            $tous || $champ === 'actor' ? $this->membres($terme) : [],
            ($tous || $champ === 'actor') && str_contains(self::SYSTEME, self::normal($terme)),
        ];
    }

    /**
     * @return list<array{string, string|null}> couples action et type d'objet dont le libellé contient le terme
     */
    private function actions(AuditLogBuilder $requete, string $terme): array
    {
        $cherche = self::normal($terme);
        $couples = [];
        // L'export s'audite après le comptage et figure dans son propre CSV : son couple peut ne pas exister encore.
        $presents = [['organizations.activity.exported', 'organization']];

        foreach ($requete->toBase()->select(['action', 'subject_type'])->distinct()->get() as $ligne) {
            $presents[] = [(string) $ligne->action, is_string($ligne->subject_type) ? $ligne->subject_type : null];
        }

        foreach ($presents as [$action, $type]) {
            if (str_contains(self::normal(ActivityCatalog::label($action, $type)), $cherche)) {
                $couples[] = [$action, $type];
            }
        }

        return $couples;
    }

    /**
     * @return list<string>
     */
    private function membres(string $terme): array
    {
        $comptes = OrganizationMember::withTrashed()->whereNotNull('user_id')->pluck('user_id')->all();

        return array_values(array_map(strval(...), User::withTrashed()->whereIn('id', $comptes)->whereRaw("lower(name) like ? escape '!'", [LikePattern::contains($terme)])->pluck('id')->all()));
    }

    private static function normal(string $texte): string
    {
        return Str::lower(Str::ascii($texte));
    }
}
