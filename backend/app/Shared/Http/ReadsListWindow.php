<?php

declare(strict_types=1);

namespace App\Shared\Http;

use Illuminate\Validation\Rule;

/**
 * Paramètres communs des listes composées : recherche, tri et page.
 */
trait ReadsListWindow
{
    /**
     * @param  list<string>  $tris
     * @return array<string, list<mixed>>
     */
    protected function windowRules(array $tris): array
    {
        return [
            'q' => ['nullable', 'string', 'max:100'],
            'sort' => ['nullable', Rule::in($tris)],
            'direction' => ['nullable', Rule::in(['asc', 'desc'])],
            'page' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ];
    }

    public function text(string $cle): ?string
    {
        return $this->filled($cle) ? trim((string) $this->string($cle)) : null;
    }

    public function number(string $cle): ?int
    {
        return $this->filled($cle) ? $this->integer($cle) : null;
    }

    public function pageNumber(): int
    {
        return $this->number('page') ?? 1;
    }

    public function perPage(): int
    {
        return $this->number('per_page') ?? 25;
    }
}
