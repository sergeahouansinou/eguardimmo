<?php

declare(strict_types=1);

namespace App\Shared\Audit;

use Closure;

/**
 * Références non personnelles des objets du journal (« Bail REF », « Facture REF ») : le module qui sait les lire les enregistre,
 * celui qui sert le journal les consomme. Un type sans règle n'a ni libellé ni résultat de recherche.
 */
final class AuditSubjectLabels
{
    /** @var array<string, array{labels: Closure(list<string>): array<string, string>, matching: Closure(string): list<string>}> */
    private array $types = [];

    /**
     * @param  Closure(list<string>): array<string, string>  $labels  libellé par identifiant, dans l'organisation courante
     * @param  Closure(string): list<string>  $matching  identifiants dont la référence contient le terme
     */
    public function register(string $type, Closure $labels, Closure $matching): void
    {
        $this->types[$type] = ['labels' => $labels, 'matching' => $matching];
    }

    /**
     * @param  list<string>  $ids
     * @return array<string, string>
     */
    public function labels(string $type, array $ids): array
    {
        return isset($this->types[$type]) && $ids !== [] ? ($this->types[$type]['labels'])($ids) : [];
    }

    /**
     * @return array<string, list<string>> identifiants par type
     */
    public function matching(string $term): array
    {
        return array_filter(array_map(fn (array $t): array => ($t['matching'])($term), $this->types));
    }
}
