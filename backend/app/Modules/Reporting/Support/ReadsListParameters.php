<?php

declare(strict_types=1);

namespace App\Modules\Reporting\Support;

use Illuminate\Validation\Rule;

/**
 * Paramètres communs des listes composées de la location : recherche, vue, tri et page.
 */
trait ReadsListParameters
{
    /**
     * @param  list<string>  $champs  portées de recherche, hors `all`
     * @param  list<string>  $vues
     * @param  list<string>  $tris
     * @return array<string, list<mixed>>
     */
    protected function listRules(array $champs, array $vues, array $tris): array
    {
        return [
            'q' => ['nullable', 'string', 'max:100'],
            'search_in' => ['nullable', Rule::in(['all', ...$champs])],
            'view' => ['nullable', Rule::in($vues)],
            'sort' => ['nullable', Rule::in($tris)],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    protected function text(string $cle): ?string
    {
        return $this->filled($cle) ? trim((string) $this->string($cle)) : null;
    }

    protected function number(string $cle): ?int
    {
        return $this->filled($cle) ? $this->integer($cle) : null;
    }

    protected function page(): int
    {
        return $this->number('page') ?? 1;
    }

    protected function perPage(): int
    {
        return $this->number('per_page') ?? 25;
    }
}
